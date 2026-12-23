// MoireObservatoryLevelTests — feature R03-G22-01 T-R03G2201-004 (agent A) (data-model.md; contract
// moire-observatory-core.md). The level ranges, the ten fixed levels of `MoireObservatoryFixtures` (skies 3 × 4 …
// 12 × 12, 2 … 4 layers, periods 2 … 5, allowance 0 … 3, budget 1 … 40) that round-trip byte for byte with pinned
// fingerprints, the canonical stored form (sorted keys, no whitespace, one LF), the derived layer count, free layers,
// targets, forbidden points and start setting, `MoirePoint` (row-major order, text), `MoireSetting` (line) and
// `MoireDialEdit` encodings, at least one refusal per `r3-g22.*` load-time reason code (13) in the validation order of
// data-model.md, the accepted edges and the decode refusals for unreadable, newer-version, mistyped and non-canonical
// bytes (`encoding`).
//
// Predictions of the independent model (research S7, 2026-12-23): 09694b5c…874da2cb (fx-small), 8ea062b6…91dcad442
// (cx-parity), f6dc0808…60f4053e9 (cx-forbidden), e490a03d…37d458d53 (cx-strays), c6386907…c9a79f7e5 (pair),
// 27690138…bde110974 (trio), 739de61a…9f9c7c003 (quad), 515448a7…8a483f8 (locked), 4d541b13…90cd4a202 (wide),
// 11e64d55…277ef5a5b (tight) — the lead compares the printed values with the full predictions of research S7 before
// pinning.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

@Suite struct MoireObservatoryLevelTests {
    typealias Level = MoireObservatoryLevel
    typealias E = MoireObservatoryError
    typealias F = MoireObservatoryFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``MoireObservatoryFixtures/all()``, in order. "RECORD" until the lead pins the
    /// values printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "09694b5c9d13a1da4c630dd43d16e614de28c7ab6511a5197c49c7ce874da2cb", // r03-g22-fx-small
        "8ea062b625fedda9a4ed42303e262cd64d9bc4823517c2695a5e17b91dcad442", // r03-g22-cx-parity
        "f6dc0808659c2726b5635001ddf217e1759f78ce7650e16701883f460f4053e9", // r03-g22-cx-forbidden
        "e490a03d5cccf86514c35e371a4688bee20eca625ea257bc5018ede37d458d53", // r03-g22-cx-strays
        "c6386907e6837b7b6fbe946d3dc8f43eb87a18695aab3145088609ac9a79f7e5", // r03-g22-pair
        "27690138feca9a90ad2a02e25bb1525f6a56cb7db000224c8716955bde110974", // r03-g22-trio
        "739de61acd037bce7890c084a86988bfd7aa5ef1582cd8d12aab3dc9f9c7c003", // r03-g22-quad
        "515448a7943e7e6a0aea940eac118653e28d58a7dddc8a3aa7f021aae6a483f8", // r03-g22-locked
        "4d541b13df2dfcb48baccee7cb1440bc9d5a84005966e62a6ac547590cd4a202", // r03-g22-wide
        "11e64d557488a45d517a75d9f8ebb15f53e476fd9f2dca60b6ec304277ef5a5b", // r03-g22-tight
    ]

    /// The ids of ``MoireObservatoryFixtures/all()``, in order.
    static let ids: [String] = ["r03-g22-fx-small", "r03-g22-cx-parity", "r03-g22-cx-forbidden", "r03-g22-cx-strays",
                                "r03-g22-pair", "r03-g22-trio", "r03-g22-quad", "r03-g22-locked", "r03-g22-wide",
                                "r03-g22-tight"]

    /// The solving dials of the fixture, `2/1,0/1,2/1` (solved:2).
    static let solutionRotations: [Int] = [2, 0, 2]
    /// The offsets of the solving dials.
    static let solutionOffsets: [Int] = [1, 1, 1]

    // MARK: Refusal helpers

    /// The fixture r03-g22-fx-small (id "r03-g22-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g22-base", width: Int = 8, height: Int = 7,
                     periods: [Int] = [2, 3, 4], rotations: [Int] = [2, 7, 5], offsets: [Int] = [1, 0, 3],
                     locked: [Int] = [0], targetX: [Int] = [5, 2], targetY: [Int] = [2, 5], forbiddenX: [Int] = [6],
                     forbiddenY: [Int] = [5], allowance: Int = 2, budget: Int = 6,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, width: width, height: height, periods: periods, rotations: rotations,
                  offsets: offsets, locked: locked, targetX: targetX, targetY: targetY, forbiddenX: forbiddenX,
                  forbiddenY: forbiddenY, allowance: allowance, budget: budget,
                  certifiedImpossible: certifiedImpossible)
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

    /// Nine points of row 0 and row 1 of the fixture's sky, row-major: x of 0.0 … 7.0 and 0.1.
    static let nineX: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 0]
    /// The rows of ``nineX``.
    static let nineY: [Int] = [0, 0, 0, 0, 0, 0, 0, 0, 1]

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.minSide == 2 && Level.maxSide == 12 && Level.minLayers == 2 && Level.maxLayers == 4)
        #expect(Level.minPeriod == 2 && Level.maxPeriod == 6 && Level.rotationCount == 8)
        #expect(Level.maxTargets == 8 && Level.maxForbidden == 8 && Level.maxAllowance == 8)
        #expect(Level.maxBudget == 40 && Level.digestLimit == 4_096)
        let error: E = E(.locked, detail: "every layer locked")
        #expect(error.reasonCode == "r3-g22.locked" && error.detail == "every layer locked")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g22.locked", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 14, "13 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "sky", "layers", "periods", "rotations", "offsets", "locked",
                                  "targets", "forbidden", "allowance", "budget", "startSolved", "encoding"]
        #expect(names == expected)
    }

    // MARK: Points, settings and edits

    @Test func pointsAreRowMajorWithText() throws {
        let a: MoirePoint = MoirePoint(x: 5, y: 2)
        let b: MoirePoint = MoirePoint(x: 2, y: 5)
        let c: MoirePoint = MoirePoint(x: 7, y: 2)
        #expect(a.text == "5.2" && b.text == "2.5" && c.text == "7.2")
        #expect(MoirePoint(x: 10, y: 7).text == "10.7", "two-digit columns")
        #expect(a < b, "row 2 before row 5")
        #expect(a < c, "same row: smaller column first")
        #expect(!(c < a) && !(a < a))
        let sorted: [MoirePoint] = [b, c, a].sorted()
        #expect(sorted == [a, c, b])
        let encoded: String = String(decoding: try CanonicalJSON.data(a), as: UTF8.self)
        #expect(encoded == "{\"x\":5,\"y\":2}\n")
        let back: MoirePoint = try JSONDecoder().decode(MoirePoint.self, from: try CanonicalJSON.data(a))
        #expect(back == a)
    }

    @Test func settingLineAndEditEncoding() throws {
        let start: MoireSetting = MoireSetting(rotations: [2, 7, 5], offsets: [1, 0, 3])
        #expect(start.line == "2/1,7/0,5/3")
        let solution: MoireSetting = MoireSetting(rotations: Self.solutionRotations, offsets: Self.solutionOffsets)
        #expect(solution.line == "2/1,0/1,2/1")
        #expect(MoireSetting(rotations: [], offsets: []).line == "", "no layer")
        #expect(MoireSetting(rotations: [-1, 9], offsets: [4, -2]).line == "-1/4,9/-2", "values stored unchecked")
        let settingText: String = String(decoding: try CanonicalJSON.data(start), as: UTF8.self)
        #expect(settingText == "{\"offsets\":[1,0,3],\"rotations\":[2,7,5]}\n")
        let settingBack: MoireSetting = try JSONDecoder().decode(MoireSetting.self,
                                                                 from: try CanonicalJSON.data(start))
        #expect(settingBack == start)
        let edit: MoireDialEdit = MoireDialEdit(layer: 1, dial: .rotation, value: 0)
        #expect(edit.layer == 1 && edit.dial == .rotation && edit.value == 0)
        let editText: String = String(decoding: try CanonicalJSON.data(edit), as: UTF8.self)
        #expect(editText == "{\"dial\":\"rotation\",\"layer\":1,\"value\":0}\n")
        let editBack: MoireDialEdit = try JSONDecoder().decode(MoireDialEdit.self, from: try CanonicalJSON.data(edit))
        #expect(editBack == edit)
        #expect(MoireDial.offset.rawValue == "offset" && MoireDial.rotation.rawValue == "rotation")
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.layerCount == 3)
        #expect(small.freeLayers == [1, 2])
        let targets: [MoirePoint] = [MoirePoint(x: 5, y: 2), MoirePoint(x: 2, y: 5)]
        #expect(small.targets == targets)
        #expect(small.forbidden == [MoirePoint(x: 6, y: 5)])
        let start: MoireSetting = MoireSetting(rotations: [2, 7, 5], offsets: [1, 0, 3])
        #expect(small.startSetting == start)
        #expect(small.startSetting.line == "2/1,7/0,5/3")
        #expect(small.certifiedImpossible == false && small.version == 1)
        #expect(small.width == 8 && small.height == 7 && small.allowance == 2 && small.budget == 6)
        let quad: Level = try F.quad()
        #expect(quad.freeLayers == [1, 3], "layers 0 and 2 are locked")
        let wide: Level = try F.wide()
        #expect(wide.freeLayers == [0, 1, 2, 3], "no layer locked")
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == Self.ids.count)
        let layers: [Int] = [3, 2, 2, 2, 2, 3, 4, 3, 4, 2]
        let free: [[Int]] = [[1, 2], [1], [1], [1], [1], [1, 2], [1, 3], [2], [0, 1, 2, 3], [1]]
        let lines: [String] = ["2/1,7/0,5/3", "2/1,3/1", "2/1,6/1", "6/0,5/1", "3/2,2/2", "2/0,4/0,7/3",
                               "5/0,6/2,0/0,1/2", "4/2,5/0,7/1", "6/0,3/1,7/0,4/0", "1/0,2/2"]
        let targetCounts: [Int] = [2, 1, 1, 1, 2, 3, 3, 2, 4, 1]
        let forbiddenCounts: [Int] = [1, 0, 1, 0, 1, 2, 3, 1, 4, 2]
        let flagged: [Bool] = [false, true, true, true, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == Self.ids[index])
            #expect(level.layerCount == layers[index], "\(level.id) layers")
            #expect(level.freeLayers == free[index], "\(level.id) free layers")
            #expect(level.startSetting.line == lines[index], "\(level.id) start line")
            #expect(level.startSetting.rotations == level.rotations && level.startSetting.offsets == level.offsets)
            #expect(level.targets.count == targetCounts[index], "\(level.id) targets")
            #expect(level.forbidden.count == forbiddenCounts[index], "\(level.id) forbidden points")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            var plainFree: [Int] = []
            for layer in 0..<level.periods.count where !level.locked.contains(layer) { plainFree.append(layer) }
            #expect(level.freeLayers == plainFree, "\(level.id) plain free layers")
            for position in 0..<level.targets.count {
                let point: MoirePoint = level.targets[position]
                #expect(point.x == level.targetX[position] && point.y == level.targetY[position])
                if position > 0 { #expect(level.targets[position - 1] < point, "\(level.id) targets row-major") }
            }
            for position in 0..<level.forbidden.count {
                let point: MoirePoint = level.forbidden[position]
                #expect(point.x == level.forbiddenX[position] && point.y == level.forbiddenY[position])
                #expect(!level.targets.contains(point), "\(level.id) forbidden point \(point.text) is no target")
            }
        }
        let wide: Level = try F.wide()
        #expect(wide.width == Level.maxSide && wide.height == Level.maxSide, "the largest sky")
        #expect(wide.layerCount == Level.maxLayers && wide.budget == Level.maxBudget)
        let tight: Level = try F.tight()
        #expect(tight.budget == 1 && tight.allowance == 0 && tight.width == 3 && tight.height == 4)
    }

    // MARK: Round trips and fingerprints

    @Test func tenLevelsRoundTripByteForByte() throws {
        let levels: [Level] = try F.all()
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
            checkPin("fingerprint \(index) \(level.id)", level.fingerprint, Self.pinnedFingerprints[index])
        }
        #expect(seen.count == 10, "ten distinct fingerprints")
    }

    /// The canonical text of r03-g22-fx-small (its SHA-256 is research S7's predicted fingerprint).
    static let smallText: String = "{\"allowance\":2,\"budget\":6,\"certifiedImpossible\":false,\"forbiddenX\":[6],"
        + "\"forbiddenY\":[5],\"height\":7,\"id\":\"r03-g22-fx-small\",\"locked\":[0],\"offsets\":[1,0,3],"
        + "\"periods\":[2,3,4],\"rotations\":[2,7,5],\"targetX\":[5,2],\"targetY\":[2,5],\"version\":1,\"width\":8}\n"

    /// The canonical text of r03-g22-wide (no locked layer).
    static let wideText: String = "{\"allowance\":3,\"budget\":40,\"certifiedImpossible\":false,"
        + "\"forbiddenX\":[2,10,11,2],\"forbiddenY\":[2,7,7,9],\"height\":12,\"id\":\"r03-g22-wide\",\"locked\":[],"
        + "\"offsets\":[0,1,0,0],\"periods\":[2,3,4,5],\"rotations\":[6,3,7,4],\"targetX\":[3,2,1,0],"
        + "\"targetY\":[1,3,5,7],\"version\":1,\"width\":12}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let wide: Level = try F.wide()
        #expect(String(decoding: wide.canonicalData(), as: UTF8.self) == Self.wideText)
        let flagged: String = String(decoding: try F.cxParity().canonicalData(), as: UTF8.self)
        let flagText: Bool = flagged.contains("\"certifiedImpossible\":true")
        #expect(flagText && flagged.contains("\"forbiddenX\":[],\"forbiddenY\":[]"), "empty lists are stored")
    }

    // MARK: Refusals

    /// The refusals of the version, id, sky, layer, period, rotation, offset and locked codes.
    static func dialRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("width 1", .sky) { () throws(E) -> Level in try Self.base(width: 1) }
        add("width 13", .sky) { () throws(E) -> Level in try Self.base(width: 13) }
        add("height 1", .sky) { () throws(E) -> Level in try Self.base(height: 1) }
        add("height 13", .sky) { () throws(E) -> Level in try Self.base(height: 13) }
        add("1 layer", .layers) { () throws(E) -> Level in
            try Self.base(periods: [2], rotations: [2], offsets: [1], locked: [])
        }
        add("5 layers", .layers) { () throws(E) -> Level in
            try Self.base(periods: [2, 3, 4, 2, 2], rotations: [2, 7, 5, 0, 0], offsets: [1, 0, 3, 0, 0])
        }
        add("rotations of another length", .layers) { () throws(E) -> Level in try Self.base(rotations: [2, 7]) }
        add("offsets of another length", .layers) { () throws(E) -> Level in
            try Self.base(offsets: [1, 0, 3, 0])
        }
        add("period 1", .periods) { () throws(E) -> Level in try Self.base(periods: [1, 3, 4]) }
        add("period 7", .periods) { () throws(E) -> Level in try Self.base(periods: [2, 7, 4]) }
        add("rotation −1", .rotations) { () throws(E) -> Level in try Self.base(rotations: [2, -1, 5]) }
        add("rotation 8", .rotations) { () throws(E) -> Level in try Self.base(rotations: [2, 7, 8]) }
        add("an offset equal to its period", .offsets) { () throws(E) -> Level in
            try Self.base(offsets: [2, 0, 3])
        }
        add("offset −1", .offsets) { () throws(E) -> Level in try Self.base(offsets: [1, -1, 3]) }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 0]) }
        add("a layer locked twice", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 1]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [3]) }
        add("locked negative", .locked) { () throws(E) -> Level in try Self.base(locked: [-1]) }
        add("every layer locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) }
        return cases
    }

    /// The refusals of the target, forbidden, allowance, budget and start-setting codes.
    static func pointRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("no target", .targets) { () throws(E) -> Level in try Self.base(targetX: [], targetY: []) }
        add("9 targets", .targets) { () throws(E) -> Level in try Self.base(targetX: Self.nineX, targetY: Self.nineY) }
        add("a target outside the sky", .targets) { () throws(E) -> Level in try Self.base(targetX: [8, 2]) }
        add("a target below the sky", .targets) { () throws(E) -> Level in try Self.base(targetY: [2, 7]) }
        add("targets unsorted", .targets) { () throws(E) -> Level in
            try Self.base(targetX: [2, 5], targetY: [5, 2])
        }
        add("a target twice", .targets) { () throws(E) -> Level in try Self.base(targetX: [5, 5], targetY: [2, 2]) }
        add("unequal target lists", .targets) { () throws(E) -> Level in try Self.base(targetY: [2]) }
        add("9 forbidden points", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: Self.nineX, forbiddenY: Self.nineY)
        }
        add("a forbidden point outside the sky", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: [6], forbiddenY: [7])
        }
        add("forbidden points unsorted", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: [6, 0], forbiddenY: [5, 0])
        }
        add("a forbidden point twice", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: [6, 6], forbiddenY: [5, 5])
        }
        add("a forbidden point equal to a target", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: [5], forbiddenY: [2])
        }
        add("unequal forbidden lists", .forbidden) { () throws(E) -> Level in try Self.base(forbiddenY: []) }
        add("allowance −1", .allowance) { () throws(E) -> Level in try Self.base(allowance: -1) }
        add("allowance 9", .allowance) { () throws(E) -> Level in try Self.base(allowance: 9) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("the fixture with 2/1,0/1,2/1 as its start", .startSolved) { () throws(E) -> Level in
            try Self.base(rotations: Self.solutionRotations, offsets: Self.solutionOffsets)
        }
        add("a solving start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(rotations: Self.solutionRotations, offsets: Self.solutionOffsets,
                          certifiedImpossible: true)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.dialRefusals() + Self.pointRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g22." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 13, "at least one refusal per load-time code")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 13)
        #expect(codes == expected, "every load-time reason code (13) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let sky: E? = Self.refusal({ () throws(E) -> Level in try Self.base(width: 13) })
        #expect(sky?.detail == "sky 13x7")
        let layers: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(periods: [2], rotations: [2], offsets: [1], locked: [])
        })
        #expect(layers?.detail == "layers 1")
        let period: E? = Self.refusal({ () throws(E) -> Level in try Self.base(periods: [2, 7, 4]) })
        #expect(period?.detail == "l1 period 7")
        let rotation: E? = Self.refusal({ () throws(E) -> Level in try Self.base(rotations: [2, 7, 8]) })
        #expect(rotation?.detail == "l2 rotation 8")
        let offset: E? = Self.refusal({ () throws(E) -> Level in try Self.base(offsets: [2, 0, 3]) })
        #expect(offset?.detail == "l0 offset 2 for period 2")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1, 2]) })
        #expect(frozen?.detail == "every layer locked")
        let outside: E? = Self.refusal({ () throws(E) -> Level in try Self.base(targetX: [8, 2]) })
        #expect(outside?.detail == "targets 8.2 outside the sky")
        let clash: E? = Self.refusal({ () throws(E) -> Level in try Self.base(forbiddenX: [5], forbiddenY: [2]) })
        #expect(clash?.detail == "forbidden 5.2 is a target")
        let solved: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(rotations: Self.solutionRotations, offsets: Self.solutionOffsets)
        })
        #expect(solved?.detail == "start 2/1,0/1,2/1 solved:2")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins (one case per
    /// adjacent pair of the 13 load-time codes).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before sky", .id) { () throws(E) -> Level in try Self.base(id: "Bad", width: 1) }
        add("sky before layers", .sky) { () throws(E) -> Level in
            try Self.base(width: 13, periods: [2], rotations: [2], offsets: [1])
        }
        add("layers before periods", .layers) { () throws(E) -> Level in
            try Self.base(periods: [1], rotations: [2], offsets: [0])
        }
        add("periods before rotations", .periods) { () throws(E) -> Level in
            try Self.base(periods: [2, 7, 4], rotations: [2, 8, 5])
        }
        add("rotations before offsets", .rotations) { () throws(E) -> Level in
            try Self.base(rotations: [2, 8, 5], offsets: [1, 9, 3])
        }
        add("offsets before locked", .offsets) { () throws(E) -> Level in
            try Self.base(offsets: [1, 3, 3], locked: [3])
        }
        add("locked before targets", .locked) { () throws(E) -> Level in
            try Self.base(locked: [3], targetX: [], targetY: [])
        }
        add("targets before forbidden", .targets) { () throws(E) -> Level in
            try Self.base(targetX: [8, 2], forbiddenX: [9])
        }
        add("forbidden before allowance", .forbidden) { () throws(E) -> Level in
            try Self.base(forbiddenX: [5], forbiddenY: [2], allowance: 9)
        }
        add("allowance before budget", .allowance) { () throws(E) -> Level in
            try Self.base(allowance: 9, budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(rotations: Self.solutionRotations, offsets: Self.solutionOffsets, budget: 0)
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
        let largest: Level = try Self.base(width: 12, height: 12)
        #expect(largest.width == Level.maxSide && largest.height == Level.maxSide, "a 12 × 12 sky")
        let small: Level = try Self.base(width: 2, height: 2, targetX: [1], targetY: [1], forbiddenX: [],
                                         forbiddenY: [])
        #expect(small.width == Level.minSide && small.height == Level.minSide, "a 2 × 2 sky")
        let highOffsets: Level = try Self.base(offsets: [1, 2, 3])
        #expect(highOffsets.offsets == [1, 2, 3], "an offset of period − 1")
        let longPeriod: Level = try Self.base(periods: [2, 6, 4])
        #expect(longPeriod.periods.contains(Level.maxPeriod), "period 6")
        var everyRotation: [Int] = []
        for rotation in 0..<Level.rotationCount {
            let level: Level? = try? Self.base(rotations: [2, rotation, 5])
            if level != nil { everyRotation.append(rotation) }
        }
        #expect(everyRotation == [0, 1, 2, 3, 4, 5, 6, 7], "every rotation 0 … 7 loads")
        let noLock: Level = try Self.base(locked: [])
        #expect(noLock.freeLayers == [0, 1, 2], "no layer locked")
        let mostLocked: Level = try Self.base(locked: [0, 1])
        #expect(mostLocked.freeLayers == [2], "n − 1 layers locked")
        let eightTargets: Level = try Self.base(targetX: [0, 1, 2, 3, 4, 5, 6, 7],
                                                targetY: [0, 0, 0, 0, 0, 0, 0, 0])
        #expect(eightTargets.targets.count == Level.maxTargets, "8 targets")
        let eightForbidden: Level = try Self.base(forbiddenX: [0, 1, 2, 3, 4, 5, 6, 7],
                                                  forbiddenY: [0, 0, 0, 0, 0, 0, 0, 0])
        #expect(eightForbidden.forbidden.count == Level.maxForbidden, "8 forbidden points")
        let noForbidden: Level = try Self.base(forbiddenX: [], forbiddenY: [])
        #expect(noForbidden.forbidden.isEmpty, "no forbidden point")
        let strict: Level = try Self.base(allowance: 0)
        let loose: Level = try Self.base(allowance: 8)
        #expect(strict.allowance == 0 && loose.allowance == Level.maxAllowance, "allowance 0 and 8")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == Level.maxBudget, "budget 1 and 40")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let quad: Level = try F.quad()
        #expect(quad.layerCount == Level.maxLayers, "four layers")
        let pair: Level = try F.pair()
        #expect(pair.layerCount == Level.minLayers, "two layers")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g22.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g22.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g22.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[0],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nestedTargets: String = text.replacingOccurrences(of: "\"targetX\":[5,2]", with: "\"targetX\":[[5],[2]]")
        #expect(Self.decodeRefusal(nestedTargets)?.detail == "unreadable", "the targets are a flat array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g22.budget", "decoding re-checks the rules")
        let periods: String = text.replacingOccurrences(of: "\"periods\":[2,3,4]", with: "\"periods\":[2,7,4]")
        #expect(Self.decodeRefusal(periods)?.reasonCode == "r3-g22.periods")
        let clash: String = text.replacingOccurrences(of: "\"forbiddenX\":[6],\"forbiddenY\":[5]",
                                                      with: "\"forbiddenX\":[5],\"forbiddenY\":[2]")
        #expect(Self.decodeRefusal(clash)?.reasonCode == "r3-g22.forbidden", "a forbidden target")
        let solvedText: String = text.replacingOccurrences(of: "\"offsets\":[1,0,3]", with: "\"offsets\":[1,1,1]")
            .replacingOccurrences(of: "\"rotations\":[2,7,5]", with: "\"rotations\":[2,0,2]")
        #expect(Self.decodeRefusal(solvedText)?.reasonCode == "r3-g22.startSolved", "a solving start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g22.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"allowance\":2,\"budget\":6,",
                                                          with: "{\"budget\":6,\"allowance\":2,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g22-fx-small\",",
                                                        with: "\"id\":\"r03-g22-fx-small\",\"layerCount\":3,")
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
        let wide: Level = try F.wide()
        #expect(try Level.decode(Data(Self.wideText.utf8)) == wide, "a level without locked layers round-trips")
    }

    // MARK: Fixture helpers

    @Test func variantRevalidatesTheCopy() throws {
        let small: Level = try F.fxSmall()
        let same: Level? = F.variant(small)
        #expect(same == small, "no replacement gives the level itself")
        let open: Level? = F.variant(small, forbidden: [])
        #expect(open?.forbidden.isEmpty == true && open?.targets == small.targets, "without the forbidden point")
        let loose: Level? = F.variant(small, allowance: 8)
        #expect(loose?.allowance == 8)
        let clash: Level? = F.variant(small, forbidden: [MoirePoint(x: 5, y: 2)])
        #expect(clash == nil, "a forbidden target is refused")
        let solution: MoireSetting = MoireSetting(rotations: Self.solutionRotations, offsets: Self.solutionOffsets)
        let solvedStart: Level? = F.variant(small, start: solution)
        #expect(solvedStart == nil, "a solving start is refused")
        let parsed: MoireSetting = IndependentSky.setting("2/1,0/1,2/1")
        #expect(parsed == solution && parsed.line == "2/1,0/1,2/1")
    }
}
