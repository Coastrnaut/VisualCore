// WavefrontWeaverLevelTests — feature R03-G18-01 T-R03G1801-007 (FR-R03G1801-001 … 003; SC-R03G1801-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `WeaverFixtures` (2 … 64 cells, 1 … 4 sources, 0 … 16
// rocks, 1 … 8 targets, 0 … 8 forbidden cells) that round-trip byte for byte with pinned fingerprints, the canonical
// stored form (sorted keys, no whitespace, cells as [x, y, z] arrays, one LF), the derived lattice size, wave number,
// cells, cell indices, movable and tunable sources, start state and rocks, at least one refusal per `r3-g18.*` reason
// code in the validation order of data-model.md, the accepted edges and the decode refusals for unreadable,
// newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (pins.py, outside the repository, 2026-12-23): the fixture's movable sources
// 0, 1, tunable source 1, 18 cells with index 9 at (0, 0, 1); the fingerprints are the SHA-256 of the canonical bytes,
// predicted for the ten levels in order: 3280ea35…cf3b2c1e (fx-small), ff76a3c0…2248f155 (cx-parity),
// e582ce1c…5b6f9b6d (cx-coherence), 190f2693…5c831424 (cx-wrap), 7f8a22be…c69b663f (line), f4ffc11e…f76e34bf (tall),
// abda657d…14b39910 (slab), 5c47556a…baa88ba3 (duo), 85cb1ca8…a3baf35e (cube), 0a8a2332…4beb1afc (line-long) — the
// lead compares the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

@Suite struct WavefrontWeaverLevelTests {
    typealias Level = WavefrontWeaverLevel
    typealias E = WavefrontWeaverError
    typealias F = WeaverFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``WeaverFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "3280ea35ccb0300754158b11b7a3f59a1261e64ea19322d928476c2ccf3b2c1e", // r03-g18-fx-small
        "ff76a3c0fa79b7ee86e2d6a9d28018e5adce3aee1e9fd0a3efd52e742248f155", // r03-g18-cx-parity
        "e582ce1c1d11ae346ac06b5613f1bbdb8e89acb7e8f42e314f397b8e5b6f9b6d", // r03-g18-cx-coherence
        "190f26932e039f2dada8c186f304c1c966138ce27f8d0c00d042a2c55c831424", // r03-g18-cx-wrap
        "7f8a22bef25cd256bbf8030d50cc35b20d0744db6c1b1655c60068cac69b663f", // r03-g18-line
        "f4ffc11e9dbb3b58501029bdc608bd265aaa2c6d3cf363369d4a7e90f76e34bf", // r03-g18-tall
        "abda657d69a483fd75c070f92b4343c9ee7288857f99678817e23a5114b39910", // r03-g18-slab
        "5c47556a82c12152a524806d1e2be9cd0ecf784df7903f1c1ffa3cbebaa88ba3", // r03-g18-duo
        "85cb1ca8c7e42f2b5f3d74ca0b520388a070b662129325cd753d15faa3baf35e", // r03-g18-cube
        "0a8a23324817fd9f55132940d2f2e0d57e734f0844ffd1a81a8f6d754beb1afc", // r03-g18-line-long
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g18-fx-small (id "r03-g18-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g18-base", size: [Int] = [3, 3, 2], wavelength: Int = 3,
                     sourceCells: [[Int]] = [[0, 0, 1], [2, 0, 0]], sourcePhases: [Int] = [4, 10],
                     anchored: [Int] = [], locked: [Int] = [0], rockCells: [[Int]] = [[0, 1, 1]],
                     targetCells: [[Int]] = [[2, 2, 0], [0, 1, 0], [1, 1, 1]],
                     forbiddenCells: [[Int]] = [[2, 1, 1]], budget: Int = 10,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, size: size, wavelength: wavelength, sourceCells: sourceCells,
                  sourcePhases: sourcePhases, anchored: anchored, locked: locked, rockCells: rockCells,
                  targetCells: targetCells, forbiddenCells: forbiddenCells, budget: budget,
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
        #expect(Level.maxSide == 4 && Level.minCells == 2 && Level.maxCells == 64)
        #expect(Level.maxSources == 4 && Level.maxRocks == 16 && Level.maxTargets == 8 && Level.maxForbidden == 8)
        #expect(Level.maxBudget == 60 && Level.digestLimit == 4_096 && Level.scale == 8 && Level.steps == 12)
        #expect(Level.wavelengths == [2, 3, 4, 6, 12])
        let error: E = E(.cells, detail: "source 1 cell 0,1,1 is on a rock")
        #expect(error.reasonCode == "r3-g18.cells" && error.detail == "source 1 cell 0,1,1 is on a rock", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g18.cells", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 14, "13 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "size", "wavelength", "sources", "anchored", "locked", "rocks", "targets",
                          "forbidden", "cells", "budget", "startSolved", "encoding"])
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.latticeSize == GridPoint(x: 3, y: 3, z: 2))
        #expect(small.waveNumber == 4, "12 / λ for λ 3")
        let cells: [GridPoint] = small.cells
        #expect(cells.count == 18)
        #expect(cells[0] == GridPoint(x: 0, y: 0, z: 0) && cells[1] == GridPoint(x: 1, y: 0, z: 0), "x fastest")
        #expect(cells[3] == GridPoint(x: 0, y: 1, z: 0) && cells[9] == GridPoint(x: 0, y: 0, z: 1), "then y, then z")
        #expect(cells[17] == GridPoint(x: 2, y: 2, z: 1))
        let plain: [[Int]] = F.plainCells(small)
        for index in 0..<cells.count {
            #expect(F.plainTriple(cells[index]) == plain[index], "cell \(index)")
            #expect(small.cellIndex(cells[index]) == index, "cellIndex inverts cells at \(index)")
        }
        let outside: [GridPoint] = [GridPoint(x: 3, y: 0, z: 0), GridPoint(x: 0, y: 3, z: 0),
                                    GridPoint(x: 0, y: 0, z: 2), GridPoint(x: -1, y: 0, z: 0),
                                    GridPoint(x: Int.max, y: 0, z: 0)]
        for cell in outside { #expect(small.cellIndex(cell) == nil, "\(cell) is outside") }
        #expect(small.movableSources == [0, 1])
        #expect(small.tunableSources == [1])
        let start: WeaveState = small.startState
        #expect(start == F.state([[0, 0, 1], [2, 0, 0]], [4, 10]))
        #expect(start.line == "0,0,1p4;2,0,0p10")
        #expect(F.fxSolution.line == "0,0,1p4;2,2,0p0")
        var rocks: Int = 0
        for cell in cells {
            let expected: Bool = cell == GridPoint(x: 0, y: 1, z: 1)
            #expect(small.isRock(cell) == expected, "isRock at \(cell)")
            if small.isRock(cell) { rocks += 1 }
        }
        #expect(rocks == 1, "one rock in 18 cells")
        #expect(!small.isRock(GridPoint(x: 0, y: 1, z: 2)), "a cell outside the lattice")
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        let cellCounts: [Int] = [18, 3, 3, 2, 3, 4, 12, 18, 64, 3]
        let waveNumbers: [Int] = [4, 6, 1, 1, 4, 3, 2, 4, 1, 4]
        let flagged: [Bool] = [false, true, false, false, false, true, true, false, true, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.cells.count == cellCounts[index], "\(level.id) cells")
            #expect(level.waveNumber == waveNumbers[index], "\(level.id) wave number")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            #expect(level.startState == F.plainStart(level), "\(level.id) start")
            #expect(level.startState.line == F.plainLine(level.startState), "\(level.id) start line")
            let size: GridPoint = GridPoint(x: level.size[0], y: level.size[1], z: level.size[2])
            #expect(level.latticeSize == size, "\(level.id) lattice size")
            var movable: [Int] = []
            var tunable: [Int] = []
            for source in 0..<level.sourceCells.count {
                if !level.anchored.contains(source) { movable.append(source) }
                if !level.locked.contains(source) { tunable.append(source) }
            }
            #expect(level.movableSources == movable && level.tunableSources == tunable, "\(level.id) sources")
            let plain: [[Int]] = F.plainCells(level)
            var mismatches: Int = 0
            for position in 0..<plain.count {
                let cell: GridPoint = GridPoint(x: plain[position][0], y: plain[position][1], z: plain[position][2])
                if level.cellIndex(cell) != position || level.cells[position] != cell { mismatches += 1 }
                var rock: Bool = false
                for stored in level.rockCells where stored == plain[position] { rock = true }
                if level.isRock(cell) != rock { mismatches += 1 }
            }
            #expect(mismatches == 0, "\(level.id): cells, indices and rocks")
        }
        let cube: Level = try F.cube()
        #expect(cube.size == [4, 4, 4] && cube.sourceCells.count == 4 && cube.rockCells.count == 16)
        #expect(cube.targetCells.count == 8 && cube.forbiddenCells.count == 8 && cube.budget == 60, "every maximum")
        #expect(cube.movableSources == [1, 3] && cube.tunableSources == [0, 2])
        let coherence: Level = try F.cxCoherence()
        #expect(coherence.movableSources.isEmpty && coherence.tunableSources == [0, 1], "both anchored, both tunable")
        let long: Level = try F.lineLong()
        let short: Level = try F.line()
        #expect(long.budget == 60 && short.budget == 5 && long.sourceCells == short.sourceCells)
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

    /// The canonical text of r03-g18-fx-small, from the independent model.
    static let smallText: String = "{\"anchored\":[],\"budget\":10,\"certifiedImpossible\":false,"
        + "\"forbiddenCells\":[[2,1,1]],\"id\":\"r03-g18-fx-small\",\"locked\":[0],\"rockCells\":[[0,1,1]],"
        + "\"size\":[3,3,2],\"sourceCells\":[[0,0,1],[2,0,0]],\"sourcePhases\":[4,10],"
        + "\"targetCells\":[[2,2,0],[0,1,0],[1,1,1]],\"version\":1,\"wavelength\":3}\n"

    /// The canonical text of r03-g18-line (no rocks, no forbidden cells, nothing locked).
    static let lineText: String = "{\"anchored\":[0],\"budget\":5,\"certifiedImpossible\":false,"
        + "\"forbiddenCells\":[],\"id\":\"r03-g18-line\",\"locked\":[],\"rockCells\":[],\"size\":[3,1,1],"
        + "\"sourceCells\":[[0,0,0]],\"sourcePhases\":[0],\"targetCells\":[[2,0,0]],\"version\":1,"
        + "\"wavelength\":3}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let line: Level = try F.line()
        #expect(String(decoding: line.canonicalData(), as: UTF8.self) == Self.lineText)
        let flagged: String = String(decoding: try F.cxParity().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"anchored\":[]"))
        let state: Data = try CanonicalJSON.data(F.state([[0, 0, 1]], [4]))
        let stateText: String = "{\"phases\":[4],\"positions\":[{\"x\":0,\"y\":0,\"z\":1}]}\n"
        #expect(String(decoding: state, as: UTF8.self) == stateText, "a state encodes its phases and positions")
        let back: WeaveState = try JSONDecoder().decode(WeaveState.self, from: try CanonicalJSON.data(F.fxSolution))
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// The refusals of the version, id, size, wavelength, source, anchored and locked codes, each with a single bad
    /// value.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("a side 0", .size) { () throws(E) -> Level in try Self.base(size: [0, 3, 2]) }
        add("a side 5", .size) { () throws(E) -> Level in try Self.base(size: [4, 4, 5]) }
        add("two sides only", .size) { () throws(E) -> Level in try Self.base(size: [3, 3]) }
        add("1 cell", .size) { () throws(E) -> Level in try Self.base(size: [1, 1, 1]) }
        add("wavelength 5", .wavelength) { () throws(E) -> Level in try Self.base(wavelength: 5) }
        add("wavelength 1", .wavelength) { () throws(E) -> Level in try Self.base(wavelength: 1) }
        add("no source", .sources) { () throws(E) -> Level in
            try Self.base(sourceCells: [], sourcePhases: [], locked: [])
        }
        add("five sources", .sources) { () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 0], [1, 0, 0], [2, 0, 0], [0, 0, 1], [1, 0, 1]],
                          sourcePhases: [0, 0, 0, 0, 0])
        }
        add("source lists of unequal length", .sources) { () throws(E) -> Level in try Self.base(sourcePhases: [4]) }
        add("a phase 12", .sources) { () throws(E) -> Level in try Self.base(sourcePhases: [4, 12]) }
        add("a phase −1", .sources) { () throws(E) -> Level in try Self.base(sourcePhases: [-1, 10]) }
        add("anchored unsorted", .anchored) { () throws(E) -> Level in try Self.base(anchored: [1, 0]) }
        add("anchored repeated", .anchored) { () throws(E) -> Level in try Self.base(anchored: [0, 0]) }
        add("anchored out of range", .anchored) { () throws(E) -> Level in try Self.base(anchored: [2]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 2]) }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 0]) }
        add("locked repeated", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 0]) }
        add("every source anchored and locked", .locked) { () throws(E) -> Level in
            try Self.base(anchored: [0, 1], locked: [0, 1])
        }
        return cases
    }

    /// The refusals of the rock, target, forbidden, cell, budget and start codes, each with a single bad value.
    static func objectRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("seventeen rocks", .rocks) { () throws(E) -> Level in
            try Self.base(rockCells: Self.repeated([2, 1, 0], 17))
        }
        add("no target", .targets) { () throws(E) -> Level in try Self.base(targetCells: []) }
        add("nine targets", .targets) { () throws(E) -> Level in
            try Self.base(targetCells: Self.repeated([1, 2, 1], 9))
        }
        add("nine forbidden cells", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenCells: Self.repeated([1, 2, 1], 9))
        }
        add("a cell with two coordinates", .cells) { () throws(E) -> Level in try Self.base(rockCells: [[0, 1]]) }
        add("a coordinate outside the lattice", .cells) { () throws(E) -> Level in
            try Self.base(rockCells: [[0, 1, 2]])
        }
        add("a negative coordinate", .cells) { () throws(E) -> Level in
            try Self.base(targetCells: [[2, 2, 0], [0, -1, 0], [1, 1, 1]])
        }
        add("two sources on one cell", .cells) { () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 1], [0, 0, 1]])
        }
        add("a repeated target", .cells) { () throws(E) -> Level in
            try Self.base(targetCells: [[2, 2, 0], [0, 1, 0], [2, 2, 0]])
        }
        add("a source on a rock", .cells) { () throws(E) -> Level in try Self.base(rockCells: [[2, 0, 0]]) }
        add("a target on a rock", .cells) { () throws(E) -> Level in try Self.base(rockCells: [[2, 2, 0]]) }
        add("a forbidden cell on a rock", .cells) { () throws(E) -> Level in try Self.base(rockCells: [[2, 1, 1]]) }
        add("a cell both target and forbidden", .cells) { () throws(E) -> Level in
            try Self.base(forbiddenCells: [[1, 1, 1]])
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("r03-g18-line with phase 4", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g18-line", size: [3, 1, 1], wavelength: 3, sourceCells: [[0, 0, 0]],
                      sourcePhases: [4], anchored: [0], targetCells: [[2, 0, 0]], budget: 5)
        }
        add("the fixture started at its solution", .startSolved) { () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 1], [2, 2, 0]], sourcePhases: [4, 0])
        }
        add("a woven start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 1], [2, 2, 0]], sourcePhases: [4, 0], certifiedImpossible: true)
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
            #expect(error?.reasonCode == "r3-g18." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 14, "at least 14 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 13)
        #expect(codes == expected, "every load-time reason code (13) is exercised")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
        let large: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [1, 1, 1]) })
        #expect(large?.detail == "size 1,1,1 holds 1 cells")
        let side: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [4, 4, 5]) })
        #expect(side?.detail == "size 4,4,5")
        let flat: E? = Self.refusal({ () throws(E) -> Level in try Self.base(size: [3, 3]) })
        #expect(flat?.detail == "size entries 2")
        let wave: E? = Self.refusal({ () throws(E) -> Level in try Self.base(wavelength: 5) })
        #expect(wave?.detail == "wavelength 5")
        let phase: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sourcePhases: [4, 12]) })
        #expect(phase?.detail == "source 1 phase 12")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(anchored: [0, 1], locked: [0, 1]) })
        #expect(frozen?.detail == "every source anchored and locked")
        let order: E? = Self.refusal({ () throws(E) -> Level in try Self.base(anchored: [0, 0]) })
        #expect(order?.detail == "anchored order")
        let shared: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sourceCells: [[0, 0, 1], [0, 0, 1]]) })
        #expect(shared?.detail == "source 1 cell 0,0,1 repeats")
        let outside: E? = Self.refusal({ () throws(E) -> Level in try Self.base(rockCells: [[0, 1, 2]]) })
        #expect(outside?.detail == "rock 0 cell 0,1,2 is outside")
        let short: E? = Self.refusal({ () throws(E) -> Level in try Self.base(rockCells: [[0, 1]]) })
        #expect(short?.detail == "rock 0 cell has 2 coordinates")
        let stone: E? = Self.refusal({ () throws(E) -> Level in try Self.base(rockCells: [[2, 2, 0]]) })
        #expect(stone?.detail == "target 0 cell 2,2,0 is on a rock")
        let both: E? = Self.refusal({ () throws(E) -> Level in try Self.base(forbiddenCells: [[1, 1, 1]]) })
        #expect(both?.detail == "forbidden 0 cell 1,1,1 is a target")
        let woven: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 1], [2, 2, 0]], sourcePhases: [4, 0])
        })
        #expect(woven?.detail == "start 0,0,1p4;2,2,0p0 weaves")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before size", .id) { () throws(E) -> Level in try Self.base(id: "Bad", size: [5, 3, 2]) }
        add("size before wavelength", .size) { () throws(E) -> Level in
            try Self.base(size: [5, 3, 2], wavelength: 5)
        }
        add("wavelength before sources", .wavelength) { () throws(E) -> Level in
            try Self.base(wavelength: 5, sourcePhases: [4, 12])
        }
        add("sources before anchored", .sources) { () throws(E) -> Level in
            try Self.base(sourcePhases: [4, 12], anchored: [1, 0])
        }
        add("anchored before locked", .anchored) { () throws(E) -> Level in
            try Self.base(anchored: [1, 0], locked: [0, 2])
        }
        add("locked before rocks", .locked) { () throws(E) -> Level in
            try Self.base(locked: [0, 2], rockCells: Self.repeated([2, 1, 0], 17))
        }
        add("rocks before targets", .rocks) { () throws(E) -> Level in
            try Self.base(rockCells: Self.repeated([2, 1, 0], 17), targetCells: [])
        }
        add("targets before forbidden", .targets) { () throws(E) -> Level in
            try Self.base(targetCells: [], forbiddenCells: Self.repeated([1, 2, 1], 9))
        }
        add("forbidden before cells", .forbidden) { () throws(E) -> Level in
            try Self.base(rockCells: [[0, 1, 2]], forbiddenCells: Self.repeated([1, 2, 1], 9))
        }
        add("cells before budget", .cells) { () throws(E) -> Level in
            try Self.base(rockCells: [[0, 1, 2]], budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(sourceCells: [[0, 0, 1], [2, 2, 0]], sourcePhases: [4, 0], budget: 61)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 12, "one case per adjacent pair of the 13 codes")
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
        #expect(full.cells.count == 64, "64 cells")
        for wavelength in Level.wavelengths {
            let level: Level = try Self.base(wavelength: wavelength)
            #expect(level.waveNumber * wavelength == 12, "wavelength \(wavelength)")
        }
        let phases: Level = try Self.base(sourcePhases: [0, 11])
        #expect(phases.sourcePhases == [0, 11], "phases 0 and 11")
        let onTarget: Level = try Self.base(sourceCells: [[0, 0, 1], [2, 2, 0]])
        #expect(onTarget.sourceCells[1] == [2, 2, 0], "a source may stand on a target")
        let onForbidden: Level = try Self.base(sourceCells: [[0, 0, 1], [2, 1, 1]])
        #expect(onForbidden.sourceCells[1] == [2, 1, 1], "a source may stand on a forbidden cell")
        let bare: Level = try Self.base(rockCells: [], forbiddenCells: [])
        #expect(bare.rockCells.isEmpty && bare.forbiddenCells.isEmpty, "no rocks and no forbidden cells")
        let halfFrozen: Level = try Self.base(anchored: [0], locked: [0])
        #expect(halfFrozen.movableSources == [1] && halfFrozen.tunableSources == [1], "source 0 anchored and locked")
        let wrap: Level = try F.cxWrap()
        #expect(wrap.cells.count == 2, "2 cells, the smallest lattice")
        let cube: Level = try F.cube()
        #expect(cube.rockCells.count == 16 && cube.targetCells.count == 8 && cube.forbiddenCells.count == 8)
        #expect(cube.sourceCells.count == 4 && cube.cells.count == 64, "4 sources in 64 cells")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g18.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g18.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g18.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noRocks: String = text.replacingOccurrences(of: "\"rockCells\":[[0,1,1]],", with: "")
        #expect(Self.decodeRefusal(noRocks)?.detail == "unreadable", "the rock list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":\"10\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let flatCell: String = text.replacingOccurrences(of: "\"sourceCells\":[[0,0,1],", with: "\"sourceCells\":[0,")
        #expect(Self.decodeRefusal(flatCell)?.detail == "unreadable", "a cell is an array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g18.budget", "decoding re-checks the rules")
        let wave: String = text.replacingOccurrences(of: "\"wavelength\":3", with: "\"wavelength\":5")
        #expect(Self.decodeRefusal(wave)?.reasonCode == "r3-g18.wavelength")
        let crowded: String = text.replacingOccurrences(of: "\"rockCells\":[[0,1,1]]", with: "\"rockCells\":[[2,0,0]]")
        #expect(Self.decodeRefusal(crowded)?.reasonCode == "r3-g18.cells", "a source on a rock")
        let solved: String = text.replacingOccurrences(of: "\"sourceCells\":[[0,0,1],[2,0,0]],\"sourcePhases\":[4,10]",
                                                       with: "\"sourceCells\":[[0,0,1],[2,2,0]],\"sourcePhases\":[4,0]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g18.startSolved", "a woven start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\": 10")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g18.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":10,", with: "\"budget\":10,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"anchored\":[],\"budget\":10,",
                                                          with: "{\"budget\":10,\"anchored\":[],")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g18-fx-small\",",
                                                        with: "\"id\":\"r03-g18-fx-small\",\"waveNumber\":4,")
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
        let parity: Level = try F.cxParity()
        #expect(try Level.decode(parity.canonicalData()) == parity)
        let line: Level = try F.line()
        let long: Level = try F.lineLong()
        #expect(line.fingerprint != long.fingerprint, "the budget and id are part of the fingerprint")
    }
}
