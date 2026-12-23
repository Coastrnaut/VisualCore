// PhotonOrchardLevelTests — feature R03-G17-01 T-R03G1701-008 (FR-R03G1701-001 … 003; SC-R03G1701-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `OrchardFixtures` (3 … 64 cells, 1 … 4 emitters, 1 … 8
// prisms with 1 … 4 turnable, 1 … 6 fruits, 0 … 16 leaves) that round-trip byte for byte with pinned fingerprints, the
// canonical stored form (sorted keys, no whitespace, cells as [x, y, z] arrays, one LF), the derived lattice size,
// turnable prisms, start setting, setting counts and cell map, at least one refusal per `r3-g17.*` reason code in the
// validation order of data-model.md, the accepted edges and the decode refusals for unreadable, newer-version,
// mistyped and non-canonical bytes.
//
// Predictions of the independent model (predict_b.py, outside the repository, 2026-12-23): the fixture's turnable
// prisms 0, 1, 2, its start setting 3, 0, 0, 3 and its 216 settings (6 for each counterexample, 1,296 for the cube);
// the fingerprints are the SHA-256 of the canonical bytes, predicted for the ten levels in order: 4e4943a7…247ef220
// (fx-small), aab54098…360a7a04 (cx-twin), 348f88aa…d9e4cae9 (cx-stop), ac9548bc…e8642aa1 (cx-loop), e6d3c6e1…4391320e
// (line), 31ead021…9de2f05827 (tall), 1ad951d8…3488cd1ca (slab), 8286ff9d…bb96a7e795 (duo), 0e3555b6…9aab01dd7 (cube),
// 31988f00…bc1439e6 (line-long) — the lead compares the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardLevelTests {
    typealias Level = PhotonOrchardLevel
    typealias E = PhotonOrchardError
    typealias F = OrchardFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``OrchardFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "4e4943a7e3048e99b89424398ae3c2c129167b402cd400fdf44708bc247ef220", // r03-g17-fx-small
        "aab54098196942ed2777aa1b18efe8e0415b41ee5bc5b06924a1ff8f360a7a04", // r03-g17-cx-twin
        "348f88aa132a149cb682c64815fb3f7b402bd4d9fd6a607682c0e548d9e4cae9", // r03-g17-cx-stop
        "ac9548bc36c6114e26094e8cc499dae4e18f658c970109e65dcfbffce8642aa1", // r03-g17-cx-loop
        "e6d3c6e1976f0f3379af62651d3bb6b830b399e09d5ea61c21136e8b4391320e", // r03-g17-line
        "31ead021595cdc29e2dfd4f2d4c04f924eb53be1efa6e3b95e2c8a9de2f05827", // r03-g17-tall
        "1ad951d854d8b191efcc8b919ea85aba9d7536448882cd5fe24c8433488cd1ca", // r03-g17-slab
        "8286ff9dc26b9189b08a75bac7de2c94e6c7e23fc19aa838530207bb96a7e795", // r03-g17-duo
        "0e3555b628561749d7b6f66a07f21d10b33e53271bc944dc184b7922aab01dd7", // r03-g17-cube
        "31988f0037070b520cae81daa78f24daac9bb76b4ec7c3ba1a26b1c9bc1439e6", // r03-g17-line-long
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g17-fx-small (id "r03-g17-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g17-base", size: [Int] = [4, 3, 2],
                     emitterCells: [[Int]] = [[0, 0, 0], [1, 2, 1]], emitterDirections: [Int] = [0, 4],
                     emitterHues: [Int] = [0, 5], prismCells: [[Int]] = [[2, 0, 0], [2, 1, 0], [1, 1, 1], [1, 1, 0]],
                     prismShifts: [Int] = [3, 5, 2, 1], prismDirections: [Int] = [3, 0, 0, 3], pinned: [Int] = [3],
                     fruitCells: [[Int]] = [[2, 1, 1], [0, 1, 0]], fruitHues: [Int] = [8, 8],
                     leafCells: [[Int]] = [[3, 0, 0], [1, 0, 1]], budget: Int = 10,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, size: size, emitterCells: emitterCells,
                  emitterDirections: emitterDirections, emitterHues: emitterHues, prismCells: prismCells,
                  prismShifts: prismShifts, prismDirections: prismDirections, pinned: pinned, fruitCells: fruitCells,
                  fruitHues: fruitHues, leafCells: leafCells, budget: budget,
                  certifiedImpossible: certifiedImpossible)
    }

    /// `count` copies of the cell `cell`.
    static func repeated(_ cell: [Int], _ count: Int) -> [[Int]] {
        Array(repeating: cell, count: count)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(E) -> Level) -> E? {
        do {
            _ = try body()
            return nil
        } catch {
            return error
        }
    }

    /// The decode refusal of `text` (UTF-8), or nil when it decodes.
    static func decodeRefusal(_ text: String) -> E? {
        do {
            _ = try Level.decode(Data(text.utf8))
            return nil
        } catch {
            return error
        }
    }

    /// One refusal case: a label, the expected code and the build that must throw it.
    struct Refusal {
        let label: String
        let code: E.Code
        let build: () throws(E) -> Level
    }

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.maxSide == 5 && Level.minCells == 2 && Level.maxCells == 64)
        #expect(Level.maxEmitters == 4 && Level.maxPrisms == 8 && Level.maxTurnable == 4)
        #expect(Level.maxFruits == 6 && Level.maxLeaves == 16 && Level.maxBudget == 60 && Level.digestLimit == 4_096)
        let error: E = E(.cells, detail: "leaf 0 cell 2,0,0 is taken")
        #expect(error.reasonCode == "r3-g17.cells" && error.detail == "leaf 0 cell 2,0,0 is taken", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g17.cells", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 12, "11 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "size", "emitters", "prisms", "pinned", "fruits", "leaves", "cells",
                          "budget", "startSolved", "encoding"])
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.latticeSize == GridPoint(x: 4, y: 3, z: 2))
        #expect(small.turnablePrisms == [0, 1, 2])
        #expect(small.startSetting == PhotonSetting(directions: [3, 0, 0, 3]))
        #expect(small.startSetting.line == "3,0,0,3")
        #expect(F.fxSolution.line == "1,2,5,3")
        #expect(small.settingCount == 216, "6³")
        let expected: [(cell: GridPoint, object: PhotonObject)] = [
            (GridPoint(x: 0, y: 0, z: 0), .emitter(0)), (GridPoint(x: 1, y: 2, z: 1), .emitter(1)),
            (GridPoint(x: 2, y: 0, z: 0), .prism(0)), (GridPoint(x: 2, y: 1, z: 0), .prism(1)),
            (GridPoint(x: 1, y: 1, z: 1), .prism(2)), (GridPoint(x: 1, y: 1, z: 0), .prism(3)),
            (GridPoint(x: 2, y: 1, z: 1), .fruit(0)), (GridPoint(x: 0, y: 1, z: 0), .fruit(1)),
            (GridPoint(x: 3, y: 0, z: 0), .leaf(0)), (GridPoint(x: 1, y: 0, z: 1), .leaf(1)),
        ]
        for entry in expected {
            #expect(small.object(at: entry.cell) == entry.object, "object at \(entry.cell)")
        }
        var filled: Int = 0
        for x in 0..<4 {
            for y in 0..<3 {
                for z in 0..<2 where small.object(at: GridPoint(x: x, y: y, z: z)) != nil { filled += 1 }
            }
        }
        #expect(filled == 10, "ten objects; every other cell of the 24 is empty")
        #expect(small.object(at: GridPoint(x: 3, y: 2, z: 1)) == nil, "an empty cell")
        #expect(small.object(at: GridPoint(x: 0, y: 0, z: 2)) == nil, "a cell outside the lattice")
        #expect(small.object(at: GridPoint(x: -1, y: 0, z: 0)) == nil, "a negative cell")
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        let counts: [Int] = [216, 6, 6, 6, 6, 36, 36, 216, 1_296, 6]
        let flagged: [Bool] = [false, true, false, false, false, true, true, true, true, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.turnablePrisms == F.plainTurnable(level), "\(level.id) turnable prisms")
            #expect(level.settingCount == counts[index], "\(level.id) settings")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            #expect(level.startSetting == PhotonSetting(directions: level.prismDirections), "\(level.id) start")
            #expect(level.startSetting.line == F.plainLine(level.startSetting), "\(level.id) start line")
            let size: GridPoint = GridPoint(x: level.size[0], y: level.size[1], z: level.size[2])
            #expect(level.latticeSize == size, "\(level.id) lattice size")
            for prism in 0..<level.prismCells.count {
                let cell: [Int] = level.prismCells[prism]
                let point: GridPoint = GridPoint(x: cell[0], y: cell[1], z: cell[2])
                #expect(level.object(at: point) == .prism(prism), "\(level.id) prism \(prism)")
            }
        }
        #expect(levels[1].turnablePrisms == [0] && levels[2].turnablePrisms == [0], "one turnable prism")
        #expect(levels[3].turnablePrisms == [0], "cx-loop: prism 1 pinned")
        let cube: Level = try F.cube()
        #expect(cube.turnablePrisms == [1, 2, 4, 6] && cube.settingCount == 1_296, "four turnable prisms")
        #expect(cube.size == [4, 4, 4] && cube.emitterCells.count == 4 && cube.prismCells.count == 8)
        #expect(cube.fruitCells.count == 6 && cube.leafCells.count == 16, "every maximum but the budget's")
        var filled: Int = 0
        for x in 0..<4 {
            for y in 0..<4 {
                for z in 0..<4 where cube.object(at: GridPoint(x: x, y: y, z: z)) != nil { filled += 1 }
            }
        }
        #expect(filled == 34, "4 + 8 + 6 + 16 objects in 64 cells")
        let slab: Level = try F.slab()
        #expect(slab.turnablePrisms == [0, 3] && slab.pinned == [1, 2])
        let long: Level = try F.lineLong()
        let short: Level = try F.line()
        #expect(long.budget == 60 && short.budget == 5 && long.prismCells == short.prismCells)
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == 10)
        var seen: Set<String> = []
        for index in 0..<levels.count {
            let level: Level = levels[index]
            let bytes: Data = level.canonicalData()
            #expect(bytes.last == 0x0A, "\(level.id) ends with LF")
            var lineFeeds: Int = 0
            for byte in bytes {
                #expect(byte != 0x0D && byte != 0x20, "\(level.id) has no CR and no spaces")
                if byte == 0x0A { lineFeeds += 1 }
            }
            #expect(lineFeeds == 1, "\(level.id) has exactly one LF")
            let decoded: Level = try Level.decode(bytes)
            #expect(decoded == level, "\(level.id) decodes to itself")
            #expect(decoded.canonicalData() == bytes, "\(level.id) re-encodes byte for byte")
            #expect(decoded.fingerprint == level.fingerprint)
            #expect(level.fingerprint == StableHash.sha256Hex(Array(bytes)))
            #expect(level.fingerprint.count == 64)
            seen.insert(level.fingerprint)
            F.checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g17-fx-small, from the independent model.
    static let smallText: String = "{\"budget\":10,\"certifiedImpossible\":false,"
        + "\"emitterCells\":[[0,0,0],[1,2,1]],\"emitterDirections\":[0,4],\"emitterHues\":[0,5],"
        + "\"fruitCells\":[[2,1,1],[0,1,0]],\"fruitHues\":[8,8],\"id\":\"r03-g17-fx-small\","
        + "\"leafCells\":[[3,0,0],[1,0,1]],\"pinned\":[3],\"prismCells\":[[2,0,0],[2,1,0],[1,1,1],[1,1,0]],"
        + "\"prismDirections\":[3,0,0,3],\"prismShifts\":[3,5,2,1],\"size\":[4,3,2],\"version\":1}\n"

    /// The canonical text of r03-g17-line (no leaves, nothing pinned).
    static let lineText: String = "{\"budget\":5,\"certifiedImpossible\":false,\"emitterCells\":[[0,0,0]],"
        + "\"emitterDirections\":[0],\"emitterHues\":[0],\"fruitCells\":[[2,0,0]],\"fruitHues\":[4],"
        + "\"id\":\"r03-g17-line\",\"leafCells\":[],\"pinned\":[],\"prismCells\":[[1,0,0]],\"prismDirections\":[1],"
        + "\"prismShifts\":[4],\"size\":[3,1,1],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let line: Level = try F.line()
        #expect(String(decoding: line.canonicalData(), as: UTF8.self) == Self.lineText)
        let flagged: String = String(decoding: try F.cxTwin().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"pinned\":[]"))
        let setting: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: setting, as: UTF8.self) == "{\"directions\":[1,2,5,3]}\n",
                "a setting encodes as its direction list")
        let back: PhotonSetting = try JSONDecoder().decode(PhotonSetting.self, from: setting)
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// The refusals of the version, id, size, emitter and prism codes, each with a single bad value.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("a side 0", .size) { () throws(E) -> Level in try Self.base(size: [0, 3, 2]) }
        add("a side 6", .size) { () throws(E) -> Level in try Self.base(size: [6, 3, 2]) }
        add("two sides only", .size) { () throws(E) -> Level in try Self.base(size: [4, 3]) }
        add("1 cell", .size) { () throws(E) -> Level in try Self.base(size: [1, 1, 1]) }
        add("75 cells", .size) { () throws(E) -> Level in try Self.base(size: [5, 5, 3]) }
        add("no emitter", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [], emitterDirections: [], emitterHues: [])
        }
        add("five emitters", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: Self.repeated([0, 0, 0], 5), emitterDirections: [0, 0, 0, 0, 0],
                          emitterHues: [0, 0, 0, 0, 0])
        }
        add("emitter lists of unequal length", .emitters) { () throws(E) -> Level in
            try Self.base(emitterHues: [0, 5, 1])
        }
        add("an emitter direction 6", .emitters) { () throws(E) -> Level in try Self.base(emitterDirections: [0, 6]) }
        add("an emitter hue 12", .emitters) { () throws(E) -> Level in try Self.base(emitterHues: [12, 5]) }
        add("no prism", .prisms) { () throws(E) -> Level in
            try Self.base(prismCells: [], prismShifts: [], prismDirections: [], pinned: [])
        }
        add("nine prisms", .prisms) { () throws(E) -> Level in
            try Self.base(prismCells: Self.repeated([2, 0, 0], 9), prismShifts: Array(repeating: 0, count: 9),
                          prismDirections: Array(repeating: 0, count: 9), pinned: [0, 1, 2, 3, 4])
        }
        add("prism lists of unequal length", .prisms) { () throws(E) -> Level in
            try Self.base(prismShifts: [3, 5, 2])
        }
        add("a prism shift 12", .prisms) { () throws(E) -> Level in try Self.base(prismShifts: [3, 12, 2, 1]) }
        add("a prism direction −1", .prisms) { () throws(E) -> Level in
            try Self.base(prismDirections: [-1, 0, 0, 3])
        }
        return cases
    }

    /// The refusals of the pinned, fruit, leaf, cell, budget and start codes, each with a single bad value.
    static func objectRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [3, 0]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [3, 3]) }
        add("pinned out of range", .pinned) { () throws(E) -> Level in try Self.base(pinned: [3, 4]) }
        add("every prism pinned", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 1, 2, 3]) }
        add("five turnable prisms", .pinned) { () throws(E) -> Level in
            try Self.base(prismCells: [[2, 0, 0], [2, 1, 0], [1, 1, 1], [1, 1, 0], [3, 2, 1]],
                          prismShifts: [3, 5, 2, 1, 0], prismDirections: [3, 0, 0, 3, 0], pinned: [])
        }
        add("no fruit", .fruits) { () throws(E) -> Level in try Self.base(fruitCells: [], fruitHues: []) }
        add("seven fruits", .fruits) { () throws(E) -> Level in
            try Self.base(fruitCells: Self.repeated([3, 2, 1], 7), fruitHues: Array(repeating: 8, count: 7))
        }
        add("fruit lists of unequal length", .fruits) { () throws(E) -> Level in try Self.base(fruitHues: [8]) }
        add("a fruit hue 12", .fruits) { () throws(E) -> Level in try Self.base(fruitHues: [8, 12]) }
        add("seventeen leaves", .leaves) { () throws(E) -> Level in
            try Self.base(leafCells: Self.repeated([3, 2, 1], 17))
        }
        add("a cell with two coordinates", .cells) { () throws(E) -> Level in
            try Self.base(leafCells: [[3, 0, 0], [1, 0]])
        }
        add("a coordinate outside the lattice", .cells) { () throws(E) -> Level in
            try Self.base(leafCells: [[3, 0, 0], [1, 0, 2]])
        }
        add("a negative coordinate", .cells) { () throws(E) -> Level in
            try Self.base(fruitCells: [[2, 1, 1], [0, -1, 0]])
        }
        add("two objects in one cell", .cells) { () throws(E) -> Level in
            try Self.base(leafCells: [[3, 0, 0], [2, 0, 0]])
        }
        add("a [2, 1, 1] lattice holding three objects", .cells) { () throws(E) -> Level in
            try Level(id: "r03-g17-pair", size: [2, 1, 1], emitterCells: [[0, 0, 0]], emitterDirections: [0],
                      emitterHues: [0], prismCells: [[1, 0, 0]], prismShifts: [0], prismDirections: [3],
                      fruitCells: [[0, 0, 0]], fruitHues: [0], budget: 5)
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("a start that already solves", .startSolved) { () throws(E) -> Level in
            try Self.base(prismDirections: [1, 2, 5, 3])
        }
        add("a solved start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(prismDirections: [1, 2, 5, 3], certifiedImpossible: true)
        }
        add("r03-g17-line with its prism started at +x", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g17-line", size: [3, 1, 1], emitterCells: [[0, 0, 0]], emitterDirections: [0],
                      emitterHues: [0], prismCells: [[1, 0, 0]], prismShifts: [4], prismDirections: [0],
                      fruitCells: [[2, 0, 0]], fruitHues: [4], budget: 5)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.shapeRefusals() + Self.objectRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g17." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 12, "at least 12 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 11)
        #expect(codes == expected, "every load-time reason code (11) is exercised")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
        let large: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [5, 5, 3]) })
        #expect(large?.detail == "size 5,5,3 holds 75 cells")
        let side: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [6, 3, 2]) })
        #expect(side?.detail == "size 6,3,2")
        let flat: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [4, 3]) })
        #expect(flat?.detail == "size entries 2")
        let none: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pinned: [0, 1, 2, 3]) })
        #expect(none?.detail == "turnable prisms 0")
        let taken: E? = Self.refusal({ () throws(E) -> Level in try Self.base(leafCells: [[3, 0, 0], [2, 0, 0]]) })
        #expect(taken?.detail == "leaf 1 cell 2,0,0 is taken")
        let outside: E? = Self.refusal({ () throws(E) -> Level in try Self.base(leafCells: [[3, 0, 0], [1, 0, 2]]) })
        #expect(outside?.detail == "leaf 1 cell 1,0,2 is outside")
        let short: E? = Self.refusal({ () throws(E) -> Level in try Self.base(leafCells: [[3, 0, 0], [1, 0]]) })
        #expect(short?.detail == "leaf 1 cell has 2 coordinates")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(prismDirections: [1, 2, 5, 3]) })
        #expect(solved?.detail == "start 1,2,5,3 solves")
        let hue: E? = Self.refusal({ () throws(E) -> Level in try Self.base(emitterHues: [12, 5]) })
        #expect(hue?.detail == "emitter 0 hue 12")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before size", .id) { () throws(E) -> Level in try Self.base(id: "Bad", size: [6, 3, 2]) }
        add("size before emitters", .size) { () throws(E) -> Level in
            try Self.base(size: [6, 3, 2], emitterHues: [12, 5])
        }
        add("emitters before prisms", .emitters) { () throws(E) -> Level in
            try Self.base(emitterHues: [12, 5], prismShifts: [3, 12, 2, 1])
        }
        add("prisms before pinned", .prisms) { () throws(E) -> Level in
            try Self.base(prismShifts: [3, 12, 2, 1], pinned: [0, 1, 2, 3])
        }
        add("pinned before fruits", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [3, 3], fruitHues: [8, 12])
        }
        add("fruits before leaves", .fruits) { () throws(E) -> Level in
            try Self.base(fruitHues: [8, 12], leafCells: Self.repeated([3, 2, 1], 17))
        }
        add("leaves before cells", .leaves) { () throws(E) -> Level in
            try Self.base(leafCells: Self.repeated([2, 0, 0], 17))
        }
        add("cells before budget", .cells) { () throws(E) -> Level in
            try Self.base(leafCells: [[3, 0, 0], [1, 0, 2]], budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(prismDirections: [1, 2, 5, 3], budget: 61)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 10, "one case per adjacent pair of the 11 codes")
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code, "\(refusalCase.label): \(error?.reasonCode ?? "accepted")")
        }
    }

    @Test func edgesThatAreAccepted() throws {
        let longID: Level = try Self.base(id: String(repeating: "z", count: 32))
        #expect(longID.id.count == 32, "an id of 32")
        let one: Level = try Self.base(budget: 1)
        let sixty: Level = try Self.base(budget: 60)
        #expect(one.budget == 1 && sixty.budget == 60, "budget 1 and 60")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the solver proves it)")
        let full: Level = try Self.base(size: [4, 4, 4])
        #expect(full.latticeSize == GridPoint(x: 4, y: 4, z: 4), "64 cells")
        let wide: Level = try Self.base(size: [5, 3, 2])
        #expect(wide.size == [5, 3, 2], "a side of 5")
        let line: Level = try F.line()
        #expect(line.size == [3, 1, 1] && line.leafCells.isEmpty && line.pinned.isEmpty, "3 cells, the smallest")
        let hues: Level = try Self.base(emitterHues: [11, 0], fruitHues: [0, 11])
        #expect(hues.emitterHues == [11, 0] && hues.fruitHues == [0, 11], "hues 0 and 11")
        let shifts: Level = try Self.base(prismShifts: [0, 11, 0, 11])
        #expect(shifts.prismShifts == [0, 11, 0, 11], "shifts 0 and 11")
        let free: Level = try Self.base(pinned: [])
        #expect(free.turnablePrisms == [0, 1, 2, 3] && free.settingCount == 1_296, "4 turnable prisms")
        let bare: Level = try Self.base(leafCells: [])
        #expect(bare.leafCells.isEmpty, "no leaves")
        let cube: Level = try F.cube()
        #expect(cube.leafCells.count == 16 && cube.fruitCells.count == 6, "16 leaves and 6 fruits")
        #expect(cube.emitterCells.count == 4 && cube.prismCells.count == 8, "4 emitters and 8 prisms")
        let twoCells: E? = Self.refusal({ () throws(E) -> Level in
            try Level(id: "r03-g17-pair", size: [2, 1, 1], emitterCells: [[0, 0, 0]], emitterDirections: [0],
                      emitterHues: [0], prismCells: [[1, 0, 0]], prismShifts: [0], prismDirections: [3],
                      fruitCells: [[0, 0, 0]], fruitHues: [0], budget: 5)
        })
        #expect(twoCells?.code == .cells, "a 2-cell lattice passes the size rule but holds no valid level")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g17.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g17.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g17.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLeaves: String = text.replacingOccurrences(of: "\"leafCells\":[[3,0,0],[1,0,1]],", with: "")
        #expect(Self.decodeRefusal(noLeaves)?.detail == "unreadable", "the leaf list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":\"10\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let flatCell: String = text.replacingOccurrences(of: "\"emitterCells\":[[0,0,0],",
                                                         with: "\"emitterCells\":[0,")
        #expect(Self.decodeRefusal(flatCell)?.detail == "unreadable", "a cell is an array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g17.budget", "decoding re-checks the rules")
        let large: String = text.replacingOccurrences(of: "\"size\":[4,3,2]", with: "\"size\":[5,5,3]")
        #expect(Self.decodeRefusal(large)?.reasonCode == "r3-g17.size", "75 cells")
        let crowded: String = text.replacingOccurrences(of: "\"leafCells\":[[3,0,0],[1,0,1]]",
                                                        with: "\"leafCells\":[[3,0,0],[2,0,0]]")
        #expect(Self.decodeRefusal(crowded)?.reasonCode == "r3-g17.cells", "two objects in one cell")
        let solved: String = text.replacingOccurrences(of: "\"prismDirections\":[3,0,0,3]",
                                                       with: "\"prismDirections\":[1,2,5,3]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g17.startSolved", "a solved start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\": 10")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g17.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":10,", with: "\"budget\":10,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":10,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":10,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g17-fx-small\",",
                                                        with: "\"id\":\"r03-g17-fx-small\",\"settingCount\":216,")
        #expect(Self.decodeRefusal(derived)?.detail == "noncanonical", "a derived field is not stored")
    }

    @Test func decodeKeepsTheCertifiedFlag() throws {
        let flagged: String = Self.smallText.replacingOccurrences(of: "\"certifiedImpossible\":false",
                                                                  with: "\"certifiedImpossible\":true")
        let decoded: Level = try Level.decode(Data(flagged.utf8))
        #expect(decoded.certifiedImpossible, "the flag round-trips")
        #expect(decoded.canonicalData() == Data(flagged.utf8))
        let plain: Level = try F.fxSmall()
        #expect(decoded.fingerprint != plain.fingerprint, "the flag is part of the fingerprint")
        let twin: Level = try F.cxTwin()
        #expect(try Level.decode(twin.canonicalData()) == twin)
        let line: Level = try F.line()
        let long: Level = try F.lineLong()
        #expect(line.fingerprint != long.fingerprint, "the budget and id are part of the fingerprint")
    }
}
