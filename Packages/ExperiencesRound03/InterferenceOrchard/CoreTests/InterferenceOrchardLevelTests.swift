// InterferenceOrchardLevelTests — feature R03-G15-01 T-R03G1501-008 (FR-R03G1501-001 … 003; SC-R03G1501-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `OrchardFixtures` (grids 1 × 2 … 8 × 8, 1 … 4 emitters,
// 1 … 3 turnable, 1 … 12 spots) that round-trip byte for byte with pinned fingerprints, the canonical stored form
// (sorted keys, no whitespace, nested cell pairs, booleans, one LF), the derived turnable emitters, start setting,
// setting counts and cell points, at least one refusal per `r3-g15.*` reason code in the validation order of
// data-model.md, the accepted edges and the decode refusals for unreadable, newer-version, mistyped and non-canonical
// bytes.
//
// Predictions of the independent model (outside the repository, 2026-12-22): the fixture's turnable emitters 0, 1 and
// its 2,304 settings (48 for each counterexample); the fingerprints are the SHA-256 of the canonical bytes, predicted
// for the ten levels in order: be77e993…5d14c397 (fx-small), a9c615a7…557f6098 (cx-scorch), aad06b17…e485f8f7
// (cx-delay), f98fb4e4…3c3172f8 (cx-off), 6361b9ca…c1b8922b (strip), 8cbcdb70…f00c9f70 (duo), 8495d4a8…d56c8de2 (quad),
// 911bb244…5209398d (tall), 0dc5f159…255377e5 (even), 31a79bde…e73def25 (grove) — the lead compares the printed values
// with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardLevelTests {
    typealias Level = InterferenceOrchardLevel
    typealias E = InterferenceOrchardError
    typealias F = OrchardFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``OrchardFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedFingerprints: [String] = [
        "be77e9934847b54b35bc1e385fc375b817fa224eef4e67fa2aaee99b5d14c397", // r03-g15-fx-small
        "a9c615a78a74ca04126a60a46c7e43b17b0da5b1cbd3feae42fcbbb8557f6098", // r03-g15-cx-scorch
        "aad06b17a2ccd154e0ad67ebd861b20759f0670dcf6d87c7663b2657e485f8f7", // r03-g15-cx-delay
        "f98fb4e48b9bd87fc2d96b0f4de36f38da8750bcbbb98d0ed2845b023c3172f8", // r03-g15-cx-off
        "6361b9cadd4c30ddad6113d60b9e87c635a4af136733c44c9b4c2ac1c1b8922b", // r03-g15-strip
        "8cbcdb701ea666812ac2dcf5742f1e7da1c20a9d79b29538c92ac71bf00c9f70", // r03-g15-duo
        "8495d4a86c7177431744cbffb017ba3e76d7a5b7ce97832de5992c38d56c8de2", // r03-g15-quad
        "911bb244ead583eb17da3a0f09f7a872389ed5c69e68a9c9fd6abbca5209398d", // r03-g15-tall
        "0dc5f159308e5ada951e49acf7cccb2c9ccb442bbe14ea9dda794b0c255377e5", // r03-g15-even
        "31a79bdea660bd789dba3f89d87113a9a3ef846f0bae363003bcc969e73def25", // r03-g15-grove
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g15-fx-small (id "r03-g15-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g15-base", width: Int = 6, height: Int = 6,
                     emitterCells: [[Int]] = [[5, 0], [4, 3], [1, 2]], powers: [Int] = [1, 3, 2],
                     phases: [Int] = [3, 4, 8], pinned: [Int] = [2],
                     spotCells: [[Int]] = [[0, 0], [2, 0], [4, 5], [3, 0]],
                     growth: [Bool] = [true, true, false, false], waveNumber: Int = 2, lightThreshold: Int = 24,
                     scorchCap: Int = 40, budget: Int = 8, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, width: width, height: height, emitterCells: emitterCells, powers: powers,
                  phases: phases, pinned: pinned, spotCells: spotCells, growth: growth, waveNumber: waveNumber,
                  lightThreshold: lightThreshold, scorchCap: scorchCap, budget: budget,
                  certifiedImpossible: certifiedImpossible)
    }

    /// The r03-g15-quad layout (four emitters) with `pinned` replaced: no pin gives four turnable emitters.
    static func quad(pinned: [Int]) throws(E) -> Level {
        try Level(id: "r03-g15-quad", width: 5, height: 5, emitterCells: [[3, 1], [1, 0], [3, 2], [4, 3]],
                  powers: [3, 3, 2, 3], phases: [5, 5, 7, 2], pinned: pinned,
                  spotCells: [[1, 2], [4, 0], [0, 0], [4, 1], [2, 0], [4, 2]],
                  growth: [true, true, false, false, false, true], waveNumber: 4, lightThreshold: 18, scorchCap: 43,
                  budget: 20)
    }

    /// Thirteen distinct spot cells of the 6 × 6 grid, none on an emitter of the fixture: rows 5 and 4, then (0, 3).
    static func thirteenCells() -> [[Int]] {
        var cells: [[Int]] = []
        for row in [5, 4] {
            for column in 0..<6 { cells.append([column, row]) }
        }
        cells.append([0, 3])
        return cells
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
        #expect(Level.maxSide == 8 && Level.maxEmitters == 4 && Level.maxTurnable == 3 && Level.maxSpots == 12)
        #expect(Level.maxWaveNumber == 6 && Level.maxIntensityBound == 192 && Level.maxBudget == 60)
        #expect(Level.phaseSteps == 12 && Level.powerStops == 4 && Level.tableSteps == 24 && Level.maxIDLength == 32)
        #expect(Level.powerRange == 0...3 && Level.phaseRange == 0...11)
        let error: E = E(.spots, detail: "no growth spot")
        #expect(error.reasonCode == "r3-g15.spots" && error.detail == "no growth spot", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g15.spots", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 13, "12 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "grid", "emitters", "power", "phase", "pinned", "spots", "waveNumber",
                          "thresholds", "budget", "startSolved", "encoding"])
    }

    // MARK: Derived values

    @Test func turnableEmittersSettingsAndCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.turnableEmitters == F.turnable[index], "\(level.id) turnable emitters")
            #expect(level.turnableEmitters == F.plainTurnable(level), "\(level.id) turnable emitters, plain")
            #expect(level.settingCount == F.settingCounts[index], "\(level.id) settings")
            let start: OrchardSetting = OrchardSetting(powers: level.powers, phases: level.phases)
            #expect(level.startSetting == start, "\(level.id) start")
            #expect(level.startSetting.line == F.plainLine(start), "\(level.id) start line")
        }
        let small: Level = levels[0]
        #expect(small.turnableEmitters == [0, 1])
        #expect(small.settingCount == 2_304, "48²")
        #expect(small.startSetting.line == "a0=1,p0=3;a1=3,p1=4;a2=2,p2=8")
        #expect(F.fxSolution.line == "a0=2,p0=3;a1=2,p1=6;a2=2,p2=8")
        for index in 1...3 {
            #expect(levels[index].settingCount == 48 && levels[index].turnableEmitters == [0], "\(levels[index].id)")
        }
        #expect(levels[1].certifiedImpossible, "only cx-scorch carries the flag")
        for index in 0..<levels.count where index != 1 {
            #expect(!levels[index].certifiedImpossible, "\(levels[index].id) is not flagged")
        }
        #expect(OrchardSetting(powers: [1], phases: []).line == "", "entries past the shorter list are left out")
        var emitterCounts: Set<Int> = []
        var turnableCounts: Set<Int> = []
        var spotCounts: Set<Int> = []
        var waveNumbers: Set<Int> = []
        var smallest: Int = 64
        var largest: Int = 0
        for level in levels {
            emitterCounts.insert(level.emitterCells.count)
            turnableCounts.insert(level.turnableEmitters.count)
            spotCounts.insert(level.spotCells.count)
            waveNumbers.insert(level.waveNumber)
            smallest = min(smallest, level.width * level.height)
            largest = max(largest, level.width * level.height)
        }
        #expect(emitterCounts == [1, 2, 3, 4], "1 … 4 emitters")
        #expect(turnableCounts == [1, 2, 3], "1 … 3 turnable emitters")
        #expect(spotCounts.contains(1) && spotCounts.contains(12), "1 … 12 spots")
        #expect(waveNumbers.contains(1) && waveNumbers.contains(6), "wave numbers 1 and 6")
        #expect(smallest == 2 && largest == 64, "grids from 1 × 2 to 8 × 8")
    }

    @Test func cellPointsReadTheStoredPairs() throws {
        let small: Level = try F.fxSmall()
        #expect(small.emitterPoint(0) == GridPoint(x: 5, y: 0, z: 0))
        #expect(small.emitterPoint(2) == GridPoint(x: 1, y: 2, z: 0))
        #expect(small.spotPoint(2) == GridPoint(x: 4, y: 5, z: 0))
        #expect(small.spotPoint(3) == GridPoint(x: 3, y: 0, z: 0))
        #expect(small.emitterPoint(3) == GridPoint(x: 0, y: 0, z: 0), "outside the emitters: the origin")
        #expect(small.spotPoint(-1) == GridPoint(x: 0, y: 0, z: 0), "outside the spots: the origin")
        for level in try F.fixtures() {
            for emitter in 0..<level.emitterCells.count {
                let pair: [Int] = level.emitterCells[emitter]
                let point: GridPoint = level.emitterPoint(emitter)
                #expect(point.x == pair[0] && point.y == pair[1] && point.z == 0, "\(level.id) emitter \(emitter)")
            }
            for spot in 0..<level.spotCells.count {
                let pair: [Int] = level.spotCells[spot]
                let point: GridPoint = level.spotPoint(spot)
                #expect(point.x == pair[0] && point.y == pair[1] && point.z == 0, "\(level.id) spot \(spot)")
            }
        }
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

    /// The canonical text of r03-g15-fx-small.
    static let smallText: String = "{\"budget\":8,\"certifiedImpossible\":false,"
        + "\"emitterCells\":[[5,0],[4,3],[1,2]],\"growth\":[true,true,false,false],\"height\":6,"
        + "\"id\":\"r03-g15-fx-small\",\"lightThreshold\":24,\"phases\":[3,4,8],\"pinned\":[2],\"powers\":[1,3,2],"
        + "\"scorchCap\":40,\"spotCells\":[[0,0],[2,0],[4,5],[3,0]],\"version\":1,\"waveNumber\":2,\"width\":6}\n"

    /// The canonical text of r03-g15-strip (one emitter, nothing pinned, one spot).
    static let stripText: String = "{\"budget\":4,\"certifiedImpossible\":false,\"emitterCells\":[[0,0]],"
        + "\"growth\":[true],\"height\":2,\"id\":\"r03-g15-strip\",\"lightThreshold\":17,\"phases\":[1],"
        + "\"pinned\":[],\"powers\":[2],\"scorchCap\":28,\"spotCells\":[[0,1]],\"version\":1,\"waveNumber\":3,"
        + "\"width\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let strip: Level = try F.strip()
        #expect(String(decoding: strip.canonicalData(), as: UTF8.self) == Self.stripText)
        let flagged: String = String(decoding: try F.cxScorch().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"pinned\":[1]"))
        let setting: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: setting, as: UTF8.self) == "{\"phases\":[3,6,8],\"powers\":[2,2,2]}\n",
                "a setting encodes as its two lists")
        let back: OrchardSetting = try JSONDecoder().decode(OrchardSetting.self, from: setting)
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// The refusals of the grid, emitter, power, phase and pinned codes (data-model.md), each with a single bad value.
    static func layoutRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("version 0", .version) { () throws(E) -> Level in try Self.base(version: 0) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("width 0", .grid) { () throws(E) -> Level in try Self.base(width: 0) }
        add("width 9", .grid) { () throws(E) -> Level in try Self.base(width: 9) }
        add("height 0", .grid) { () throws(E) -> Level in try Self.base(height: 0) }
        add("height 9", .grid) { () throws(E) -> Level in try Self.base(height: 9) }
        add("no emitter", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [], powers: [], phases: [], pinned: [])
        }
        add("five emitters", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5, 0], [4, 3], [1, 2], [5, 5], [0, 5]], powers: [1, 3, 2, 1, 1],
                          phases: [3, 4, 8, 0, 0])
        }
        add("too few powers", .emitters) { () throws(E) -> Level in try Self.base(powers: [1, 3]) }
        add("too many phases", .emitters) { () throws(E) -> Level in try Self.base(phases: [3, 4, 8, 0]) }
        add("an emitter outside the grid", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[6, 0], [4, 3], [1, 2]])
        }
        add("an emitter at y −1", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5, -1], [4, 3], [1, 2]])
        }
        add("an emitter cell that is not a pair", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5, 0, 0], [4, 3], [1, 2]])
        }
        add("an emitter cell of one number", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5], [4, 3], [1, 2]])
        }
        add("two emitters on one cell", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5, 0], [4, 3], [5, 0]])
        }
        add("power −1", .power) { () throws(E) -> Level in try Self.base(powers: [-1, 3, 2]) }
        add("power 4", .power) { () throws(E) -> Level in try Self.base(powers: [1, 4, 2]) }
        add("phase −1", .phase) { () throws(E) -> Level in try Self.base(phases: [-1, 4, 8]) }
        add("phase 12", .phase) { () throws(E) -> Level in try Self.base(phases: [3, 4, 12]) }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [2, 1]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [2, 2]) }
        add("pinned outside the emitters", .pinned) { () throws(E) -> Level in try Self.base(pinned: [3]) }
        add("a negative pin", .pinned) { () throws(E) -> Level in try Self.base(pinned: [-1]) }
        add("every emitter pinned", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 1, 2]) }
        add("four turnable emitters", .pinned) { () throws(E) -> Level in try Self.quad(pinned: []) }
        return cases
    }

    /// The refusals of the spot, wave-number, threshold, budget and start codes, each with a single bad value.
    static func fieldRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("no spot", .spots) { () throws(E) -> Level in try Self.base(spotCells: [], growth: []) }
        add("13 spots", .spots) { () throws(E) -> Level in
            try Self.base(spotCells: Self.thirteenCells(), growth: Array(repeating: true, count: 13))
        }
        add("too few growth flags", .spots) { () throws(E) -> Level in try Self.base(growth: [true, true, false]) }
        add("a spot outside the grid", .spots) { () throws(E) -> Level in
            try Self.base(spotCells: [[0, 0], [2, 0], [4, 6], [3, 0]])
        }
        add("a spot cell that is not a pair", .spots) { () throws(E) -> Level in
            try Self.base(spotCells: [[0, 0], [2, 0, 1], [4, 5], [3, 0]])
        }
        add("no growth spot", .spots) { () throws(E) -> Level in
            try Self.base(growth: [false, false, false, false])
        }
        // T-R03G1501-024: a 1 × 1 grid can never hold an emitter and a spot on distinct cells, so the smallest
        // grid is refused by `spots` (the 1 × 2 strip is the smallest valid grid).
        add("a 1 × 1 grid", .spots) { () throws(E) -> Level in
            try Level(id: "r03-g15-dot", width: 1, height: 1, emitterCells: [[0, 0]], powers: [2], phases: [0],
                      pinned: [], spotCells: [[0, 0]], growth: [true], waveNumber: 3, lightThreshold: 17,
                      scorchCap: 28, budget: 4)
        }
        add("two spots on one cell", .spots) { () throws(E) -> Level in
            try Self.base(spotCells: [[0, 0], [2, 0], [4, 5], [0, 0]])
        }
        add("a spot on an emitter", .spots) { () throws(E) -> Level in
            try Self.base(spotCells: [[0, 0], [2, 0], [4, 3], [3, 0]])
        }
        add("wave number 0", .waveNumber) { () throws(E) -> Level in try Self.base(waveNumber: 0) }
        add("wave number 7", .waveNumber) { () throws(E) -> Level in try Self.base(waveNumber: 7) }
        add("light threshold 0", .thresholds) { () throws(E) -> Level in try Self.base(lightThreshold: 0) }
        add("light threshold above the cap", .thresholds) { () throws(E) -> Level in
            try Self.base(lightThreshold: 41)
        }
        add("scorch cap 193", .thresholds) { () throws(E) -> Level in try Self.base(scorchCap: 193) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("a start that already solves", .startSolved) { () throws(E) -> Level in
            try Self.base(powers: [2, 2, 2], phases: [3, 6, 8])
        }
        add("a solved start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(powers: [2, 2, 2], phases: [3, 6, 8], certifiedImpossible: true)
        }
        add("strip starting at power 2 phase 0", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g15-strip", width: 1, height: 2, emitterCells: [[0, 0]], powers: [2], phases: [0],
                      pinned: [], spotCells: [[0, 1]], growth: [true], waveNumber: 3, lightThreshold: 17,
                      scorchCap: 28, budget: 4)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.layoutRefusals() + Self.fieldRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g15." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 12, "at least 12 refusals")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 12)
        #expect(codes == expected, "every load-time reason code (12) is exercised")
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 61) })
        #expect(budget?.detail == "budget 61")
        let turnable: E? = Self.refusal({ () throws(E) -> Level in try Self.quad(pinned: []) })
        #expect(turnable?.detail == "turnable emitters 4")
        let none: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pinned: [0, 1, 2]) })
        #expect(none?.detail == "turnable emitters 0")
        let shared: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(emitterCells: [[5, 0], [4, 3], [5, 0]])
        })
        #expect(shared?.detail == "emitters 0 and 2 share a cell")
        let onEmitter: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(spotCells: [[0, 0], [2, 0], [4, 3], [3, 0]])
        })
        #expect(onEmitter?.detail == "spot 2 on emitter 1")
        let dormant: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(growth: [false, false, false, false])
        })
        #expect(dormant?.detail == "no growth spot")
        let grid: E? = Self.refusal({ () throws(E) -> Level in try Self.base(width: 9) })
        #expect(grid?.detail == "grid 9x6")
        let solved: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(powers: [2, 2, 2], phases: [3, 6, 8])
        })
        #expect(solved?.detail == "start a0=2,p0=3;a1=2,p1=6;a2=2,p2=8 solves")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before grid", .id) { () throws(E) -> Level in try Self.base(id: "Bad", width: 0) }
        add("grid before emitters", .grid) { () throws(E) -> Level in try Self.base(height: 9, powers: [1, 3]) }
        add("emitters before power", .emitters) { () throws(E) -> Level in
            try Self.base(emitterCells: [[5, 0], [5, 0], [1, 2]], powers: [4, 3, 2])
        }
        add("power before phase", .power) { () throws(E) -> Level in
            try Self.base(powers: [4, 3, 2], phases: [12, 4, 8])
        }
        add("phase before pinned", .phase) { () throws(E) -> Level in
            try Self.base(phases: [12, 4, 8], pinned: [2, 1])
        }
        add("pinned before spots", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [0, 1, 2], growth: [false, false, false, false])
        }
        add("spots before wave number", .spots) { () throws(E) -> Level in
            try Self.base(growth: [false, false, false, false], waveNumber: 0)
        }
        add("wave number before thresholds", .waveNumber) { () throws(E) -> Level in
            try Self.base(waveNumber: 7, lightThreshold: 41)
        }
        add("thresholds before budget", .thresholds) { () throws(E) -> Level in
            try Self.base(lightThreshold: 0, budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(powers: [2, 2, 2], phases: [3, 6, 8], budget: 61)
        }
        return cases
    }

    @Test func refusalsFollowTheValidationOrder() {
        let cases: [Refusal] = Self.orderRefusals()
        #expect(cases.count == 11, "one case per adjacent pair of the 12 codes")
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
        let phases: Level = try Self.base(phases: [0, 11, 8])
        #expect(phases.phases == [0, 11, 8], "phases 0 and 11")
        let powers: Level = try Self.base(powers: [0, 3, 2])
        #expect(powers.powers == [0, 3, 2], "powers 0 and 3 (an emitter may start off)")
        let equal: Level = try Self.base(lightThreshold: 40)
        #expect(equal.lightThreshold == equal.scorchCap, "light threshold equal to the scorch cap")
        let cap: Level = try Self.base(scorchCap: 192)
        #expect(cap.scorchCap == 192, "scorch cap 192")
        let low: Level = try Self.base(lightThreshold: 1)
        #expect(low.lightThreshold == 1, "light threshold 1")
        let large: Level = try Self.base(width: 8, height: 8)
        #expect(large.width == 8 && large.height == 8, "an 8 × 8 grid")
        let six: Level = try Self.base(waveNumber: 6)
        #expect(six.waveNumber == 6, "wave number 6")
        let strip: Level = try F.strip()
        #expect(strip.width == 1 && strip.pinned.isEmpty && strip.turnableEmitters == [0], "one free emitter")
        let grove: Level = try F.grove()
        #expect(grove.turnableEmitters.count == 3 && grove.settingCount == 110_592, "three turnable emitters")
        #expect(grove.spotCells.count == 12 && grove.emitterCells.count == 4 && grove.budget == 60, "the bounds")
        let threePinned: Level = try Self.quad(pinned: [0, 1, 3])
        #expect(threePinned.turnableEmitters == [2], "three of four emitters pinned")
        let even: Level = try F.even()
        #expect(even.lightThreshold == 14 && even.scorchCap == 14, "a level with T = S")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g15.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g15.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g15.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":8,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noPinned: String = text.replacingOccurrences(of: "\"pinned\":[2],", with: "")
        #expect(Self.decodeRefusal(noPinned)?.detail == "unreadable", "the pinned list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":\"8\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let flatCells: String = text.replacingOccurrences(of: "\"emitterCells\":[[5,0],[4,3],[1,2]]",
                                                          with: "\"emitterCells\":[5,0,4,3,1,2]")
        #expect(Self.decodeRefusal(flatCells)?.detail == "unreadable", "cells are nested pairs")
        let budget: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g15.budget", "decoding re-checks the rules")
        let phase: String = text.replacingOccurrences(of: "\"phases\":[3,4,8]", with: "\"phases\":[3,4,12]")
        #expect(Self.decodeRefusal(phase)?.reasonCode == "r3-g15.phase")
        let spot: String = text.replacingOccurrences(of: "[[0,0],[2,0],[4,5],[3,0]]", with: "[[0,0],[2,0],[4,5],[0,0]]")
        #expect(Self.decodeRefusal(spot)?.reasonCode == "r3-g15.spots", "a repeated spot cell")
        let solved: String = text.replacingOccurrences(of: "\"powers\":[1,3,2]", with: "\"powers\":[2,2,2]")
            .replacingOccurrences(of: "\"phases\":[3,4,8]", with: "\"phases\":[3,6,8]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g15.startSolved", "a solved start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":8", with: "\"budget\": 8")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g15.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":8,", with: "\"budget\":8,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":8,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":8,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g15-fx-small\",",
                                                        with: "\"id\":\"r03-g15-fx-small\",\"settingCount\":2304,")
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
        let scorch: Level = try F.cxScorch()
        #expect(try Level.decode(scorch.canonicalData()) == scorch)
        let delay: Level = try F.cxDelay()
        #expect(scorch.fingerprint != delay.fingerprint)
    }
}
