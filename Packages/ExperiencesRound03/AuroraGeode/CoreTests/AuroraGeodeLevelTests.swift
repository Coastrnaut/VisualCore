// AuroraGeodeLevelTests — feature R03-G23-01 T-R03G2301-007 (agent B) (data-model.md; contract aurora-geode-core.md).
// The level ranges, the ten fixed levels of `AuroraGeodeFixtures` (crystals 4 × 4 … 10 × 10, 1 … 4 sources, budget
// 1 … 40) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted keys, no
// whitespace, one LF), the derived source count, free sources and start setting, `AuroraGeodeSource` (text),
// `AuroraGeodeSetting` (line) and `AuroraGeodeEdit` encodings, at least one refusal per `r3-g23.*` load-time reason
// code (12) in the validation order of data-model.md, the accepted edges and the decode refusals for unreadable,
// newer-version, mistyped and non-canonical bytes (`encoding`).
//
// Predictions of the independent model (research S7, 2026-12-23): 88677afc…9b458d13 (fx-small), 2b58cd70…2672246a
// (cx-opposite), f518165d…f639318f (cx-spill), 2bebdce5…35c0ab93 (cx-collide), 5db1dbfe…c5d10b1b (solo),
// 36a1ec2d…12b21778 (locked), 6dc329aa…92509e20 (plain), 20462989…be00d4b1 (bevels), 8c9107b9…01c34829 (wide),
// 0684c08c…efbd0dd7 (tight) — the lead compares the printed values with the full predictions of research S7 before
// pinning. Every canonical text below was printed by the model's `level_json`.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeLevelTests {
    typealias Level = AuroraGeodeLevel
    typealias E = AuroraGeodeError
    typealias F = AuroraGeodeFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``AuroraGeodeFixtures/all()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedFingerprints: [String] = [
        "88677afc9e47b386aef20cde6d72fa52202415a86f73cc883426718a9b458d13", // r03-g23-fx-small
        "2b58cd70d4500a06105f1f7d0ca3d19eeb2b4b1e11219e48c531a1302672246a", // r03-g23-cx-opposite
        "f518165de40570db0d33348669eb0f69e1051f85d506835a7b61574ef639318f", // r03-g23-cx-spill
        "2bebdce543bd38a3dd3f97a4548fa93e81955381983ba9f1a0a8090135c0ab93", // r03-g23-cx-collide
        "5db1dbfedde3e21c7ae66ba2a55c6b3ab7c24a5ce8687b6b380ec11dc5d10b1b", // r03-g23-solo
        "36a1ec2d7b168b89d3f692f5d82b0973b9e90fbb033b301392c1d41812b21778", // r03-g23-locked
        "6dc329aa582b821a5ba403a3c779ae8cb42ab9b80a66eed288f030a292509e20", // r03-g23-plain
        "20462989c7b4213a7cfaa9ef0bd51ff3e3900c10ce959eff7c142824be00d4b1", // r03-g23-bevels
        "8c9107b96b6ea805552b9a07a8073d4f7e81e391c911b76ec6799e3101c34829", // r03-g23-wide
        "0684c08c7337b9265896ff75a619ec110ad07689703a0b1ef7ca5bacefbd0dd7", // r03-g23-tight
    ]

    /// The ids of ``AuroraGeodeFixtures/all()``, in order.
    static let ids: [String] = ["r03-g23-fx-small", "r03-g23-cx-opposite", "r03-g23-cx-spill", "r03-g23-cx-collide",
                                "r03-g23-solo", "r03-g23-locked", "r03-g23-plain", "r03-g23-bevels", "r03-g23-wide",
                                "r03-g23-tight"]

    /// The solving sources of the fixture, `3.1/3,2.1/5`: columns.
    static let solutionX: [Int] = [3, 2]
    /// The rows of the solving sources.
    static let solutionY: [Int] = [1, 1]
    /// The aims of the solving sources.
    static let solutionAims: [Int] = [3, 5]

    // MARK: Refusal helpers

    /// The fixture r03-g23-fx-small (id "r03-g23-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g23-base", width: Int = 5, height: Int = 4,
                     cuts: [Int] = [0, 0, 2, 2], sourceX: [Int] = [3, 3], sourceY: [Int] = [3, 1],
                     aims: [Int] = [2, 5], locked: [Int] = [], targets: [Int] = [0, 0, 3, 0, 2, 7, 4, 0],
                     budget: Int = 6, certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, width: width, height: height, cuts: cuts, sourceX: sourceX,
                  sourceY: sourceY, aims: aims, locked: locked, targets: targets, budget: budget,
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

    // MARK: Ranges

    @Test func rangesAndConstants() {
        #expect(Level.schemaVersion == 1)
        #expect(Level.minSide == 4 && Level.maxSide == 10 && Level.maxSources == 4)
        #expect(Level.compassCount == 8 && Level.bandCount == 3)
        #expect(Level.maxBudget == 40 && Level.digestLimit == 8_192)
        let error: E = E(.positions, detail: "s0 outside")
        #expect(error.reasonCode == "r3-g23.positions" && error.detail == "s0 outside")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g23.positions", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 13, "12 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        let expected: [String] = ["version", "id", "size", "cuts", "sources", "aims", "positions", "collision",
                                  "locked", "targets", "budget", "startSolved", "encoding"]
        #expect(names == expected)
        for code in E.Code.allCases {
            #expect(E(code, detail: "").reasonCode == "r3-g23." + code.rawValue)
        }
    }

    // MARK: Sources, settings and edits

    @Test func sourceTextSettingLineAndEditEncoding() throws {
        let first: AuroraGeodeSource = AuroraGeodeSource(x: 3, y: 3, aim: 2)
        #expect(first.text == "3.3/2")
        #expect(AuroraGeodeSource(x: 10, y: 0, aim: 7).text == "10.0/7", "two-digit columns")
        #expect(AuroraGeodeSource(x: -1, y: 4, aim: 9).text == "-1.4/9", "values stored unchecked")
        let start: AuroraGeodeSetting = AuroraGeodeSetting(sources: [first, AuroraGeodeSource(x: 3, y: 1, aim: 5)])
        #expect(start.line == "3.3/2,3.1/5")
        #expect(AuroraGeodeSetting(sources: []).line == "", "no source")
        let sourceText: String = String(decoding: try CanonicalJSON.data(first), as: UTF8.self)
        #expect(sourceText == "{\"aim\":2,\"x\":3,\"y\":3}\n")
        let settingText: String = String(decoding: try CanonicalJSON.data(start), as: UTF8.self)
        let expectedSetting: String = "{\"sources\":[{\"aim\":2,\"x\":3,\"y\":3},{\"aim\":5,\"x\":3,\"y\":1}]}\n"
        #expect(settingText == expectedSetting)
        let settingBack: AuroraGeodeSetting = try JSONDecoder().decode(AuroraGeodeSetting.self,
                                                                       from: try CanonicalJSON.data(start))
        #expect(settingBack == start)
        let edit: AuroraGeodeEdit = AuroraGeodeEdit(source: 1, kind: .step, direction: 4)
        #expect(edit.source == 1 && edit.kind == .step && edit.direction == 4)
        let editText: String = String(decoding: try CanonicalJSON.data(edit), as: UTF8.self)
        #expect(editText == "{\"direction\":4,\"kind\":\"step\",\"source\":1}\n")
        let editBack: AuroraGeodeEdit = try JSONDecoder().decode(AuroraGeodeEdit.self,
                                                                 from: try CanonicalJSON.data(edit))
        #expect(editBack == edit)
        #expect(AuroraGeodeEditKind.turn.rawValue == "turn" && AuroraGeodeEditKind.step.rawValue == "step")
    }

    // MARK: Derived values

    @Test func derivedValuesOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        #expect(small.sourceCount == 2)
        #expect(small.freeSources == [0, 1])
        let start: AuroraGeodeSetting = AuroraGeodeSetting(sources: [AuroraGeodeSource(x: 3, y: 3, aim: 2),
                                                                     AuroraGeodeSource(x: 3, y: 1, aim: 5)])
        #expect(small.startSetting == start)
        #expect(small.startSetting.line == "3.3/2,3.1/5")
        #expect(small.certifiedImpossible == false && small.version == 1)
        #expect(small.width == 5 && small.height == 4 && small.cuts == [0, 0, 2, 2] && small.budget == 6)
        #expect(small.targets == [0, 0, 3, 0, 2, 7, 4, 0])
        let locked: Level = try F.locked()
        #expect(locked.freeSources == [1], "source 0 is locked")
        let wide: Level = try F.wide()
        #expect(wide.freeSources == [0, 1, 2, 3], "no source locked")
        #expect(wide.sourceCount == Level.maxSources)
    }

    @Test func derivedValuesOfEveryLevel() throws {
        let levels: [Level] = try F.all()
        #expect(levels.count == Self.ids.count)
        let counts: [Int] = [2, 1, 1, 2, 1, 2, 2, 1, 4, 1]
        let free: [[Int]] = [[0, 1], [0], [0], [0, 1], [0], [1], [0, 1], [0], [0, 1, 2, 3], [0]]
        let lines: [String] = ["3.3/2,3.1/5", "2.2/0", "3.2/0", "2.1/0,4.3/4", "2.4/0", "5.1/5,4.3/5",
                               "2.3/4,1.2/6", "5.1/6", "6.8/6,5.4/6,7.1/1,7.2/3", "1.2/7"]
        let widths: [Int] = [5, 5, 5, 5, 6, 6, 4, 6, 10, 4]
        let heights: [Int] = [4, 4, 4, 4, 5, 5, 4, 6, 10, 4]
        let flagged: [Bool] = [false, true, true, true, false, false, false, false, false, false]
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == Self.ids[index])
            #expect(level.sourceCount == counts[index], "\(level.id) sources")
            #expect(level.freeSources == free[index], "\(level.id) free sources")
            #expect(level.startSetting.line == lines[index], "\(level.id) start line")
            #expect(level.width == widths[index] && level.height == heights[index], "\(level.id) size")
            #expect(level.certifiedImpossible == flagged[index], "\(level.id) flag")
            let lockedExpected: [Int] = level.id == "r03-g23-locked" ? [0] : []
            #expect(level.locked == lockedExpected, "\(level.id) locks only on r03-g23-locked")
            var plainFree: [Int] = []
            for source in 0..<level.aims.count where !level.locked.contains(source) { plainFree.append(source) }
            #expect(level.freeSources == plainFree, "\(level.id) plain free sources")
            for source in 0..<level.sourceCount {
                let x: Int = level.sourceX[source]
                let y: Int = level.sourceY[source]
                let inside: Bool = AuroraGeodeReference.isInterior(level, x: x, y: y)
                #expect(inside, "\(level.id) s\(source) at \(x).\(y) interior (independent evaluation)")
                let stored: AuroraGeodeSource = level.startSetting.sources[source]
                #expect(stored.x == x && stored.y == y && stored.aim == level.aims[source])
            }
            let startText: String = AuroraGeodeReference.judgeText(level, level.startSetting)
            #expect(startText != "solved", "\(level.id) start not solved (independent evaluation)")
            for facet in 0..<Level.compassCount where level.targets[facet] != 0 {
                var present: Bool = false
                for plane in AuroraGeodeReference.facets(level) where plane.index == facet { present = true }
                #expect(present, "\(level.id) target on a present facet \(facet)")
            }
        }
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

    /// The canonical text of r03-g23-fx-small (the model's `level_json`; its SHA-256 is research S7's prediction).
    static let smallText: String = "{\"aims\":[2,5],\"budget\":6,\"certifiedImpossible\":false,\"cuts\":[0,0,2,2],"
        + "\"height\":4,\"id\":\"r03-g23-fx-small\",\"locked\":[],\"sourceX\":[3,3],\"sourceY\":[3,1],"
        + "\"targets\":[0,0,3,0,2,7,4,0],\"version\":1,\"width\":5}\n"

    /// The canonical text of r03-g23-locked (source 0 locked).
    static let lockedText: String = "{\"aims\":[5,5],\"budget\":3,\"certifiedImpossible\":false,\"cuts\":[0,2,0,0],"
        + "\"height\":5,\"id\":\"r03-g23-locked\",\"locked\":[0],\"sourceX\":[5,4],\"sourceY\":[1,3],"
        + "\"targets\":[0,0,7,4,1,0,6,0],\"version\":1,\"width\":6}\n"

    /// The canonical text of r03-g23-wide (four sources, every bevel).
    static let wideText: String = "{\"aims\":[6,6,1,3],\"budget\":40,\"certifiedImpossible\":false,"
        + "\"cuts\":[3,2,3,2],\"height\":10,\"id\":\"r03-g23-wide\",\"locked\":[],\"sourceX\":[6,5,7,7],"
        + "\"sourceY\":[8,4,1,2],\"targets\":[3,6,6,4,3,4,1,2],\"version\":1,\"width\":10}\n"

    /// The canonical text of r03-g23-cx-opposite (certified impossible).
    static let oppositeText: String = "{\"aims\":[0],\"budget\":3,\"certifiedImpossible\":true,\"cuts\":[0,0,2,2],"
        + "\"height\":4,\"id\":\"r03-g23-cx-opposite\",\"locked\":[],\"sourceX\":[2],\"sourceY\":[2],"
        + "\"targets\":[2,0,0,0,2,0,0,0],\"version\":1,\"width\":5}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let locked: Level = try F.locked()
        #expect(String(decoding: locked.canonicalData(), as: UTF8.self) == Self.lockedText)
        let wide: Level = try F.wide()
        #expect(String(decoding: wide.canonicalData(), as: UTF8.self) == Self.wideText)
        let opposite: Level = try F.cxOpposite()
        #expect(String(decoding: opposite.canonicalData(), as: UTF8.self) == Self.oppositeText)
    }

    // MARK: Refusals

    /// The refusals of the version, id, size, cuts, sources, aims, positions and collision codes.
    static func crystalRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("width 3", .size) { () throws(E) -> Level in try Self.base(width: 3) }
        add("width 11", .size) { () throws(E) -> Level in try Self.base(width: 11) }
        add("height 3", .size) { () throws(E) -> Level in try Self.base(height: 3) }
        add("height 11", .size) { () throws(E) -> Level in try Self.base(height: 11) }
        add("3 cuts", .cuts) { () throws(E) -> Level in try Self.base(cuts: [0, 0, 2]) }
        add("5 cuts", .cuts) { () throws(E) -> Level in try Self.base(cuts: [0, 0, 2, 2, 0]) }
        add("a cut −1", .cuts) { () throws(E) -> Level in try Self.base(cuts: [-1, 0, 2, 2]) }
        add("a cut min(W, H) − 1", .cuts) { () throws(E) -> Level in try Self.base(cuts: [3, 0, 0, 0]) }
        add("cuts NW 2 and NE 2 on width 4", .cuts) { () throws(E) -> Level in
            try Self.base(width: 4, height: 4, cuts: [2, 2, 0, 0])
        }
        add("no source", .sources) { () throws(E) -> Level in try Self.base(sourceX: [], sourceY: [], aims: []) }
        add("5 sources", .sources) { () throws(E) -> Level in
            try Self.base(sourceX: [1, 2, 3, 4, 2], sourceY: [2, 2, 2, 2, 3], aims: [0, 0, 0, 0, 0])
        }
        add("unequal list lengths", .sources) { () throws(E) -> Level in try Self.base(sourceY: [3]) }
        add("aim −1", .aims) { () throws(E) -> Level in try Self.base(aims: [-1, 5]) }
        add("aim 8", .aims) { () throws(E) -> Level in try Self.base(aims: [2, 8]) }
        add("a source on the E facet (5, 2)", .positions) { () throws(E) -> Level in
            try Self.base(sourceX: [5, 3], sourceY: [2, 1])
        }
        add("a source on the SW bevel (1, 1)", .positions) { () throws(E) -> Level in
            try Self.base(sourceX: [1, 3], sourceY: [1, 1])
        }
        add("a source outside (7, 2)", .positions) { () throws(E) -> Level in
            try Self.base(sourceX: [7, 3], sourceY: [2, 1])
        }
        add("a source on the S side (2, 0)", .positions) { () throws(E) -> Level in
            try Self.base(sourceX: [3, 2], sourceY: [3, 0])
        }
        add("two sources on one point", .collision) { () throws(E) -> Level in
            try Self.base(sourceX: [3, 3], sourceY: [1, 1])
        }
        return cases
    }

    /// The refusals of the locked, targets, budget and start-setting codes.
    static func ruleRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("locked unsorted", .locked) { () throws(E) -> Level in try Self.base(locked: [1, 0]) }
        add("a source locked twice", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 0]) }
        add("locked out of range", .locked) { () throws(E) -> Level in try Self.base(locked: [2]) }
        add("locked negative", .locked) { () throws(E) -> Level in try Self.base(locked: [-1]) }
        add("every source locked", .locked) { () throws(E) -> Level in try Self.base(locked: [0, 1]) }
        add("7 masks", .targets) { () throws(E) -> Level in try Self.base(targets: [0, 0, 3, 0, 2, 7, 4]) }
        add("9 masks", .targets) { () throws(E) -> Level in try Self.base(targets: [0, 0, 3, 0, 2, 7, 4, 0, 0]) }
        add("a mask 8", .targets) { () throws(E) -> Level in try Self.base(targets: [0, 0, 8, 0, 2, 7, 4, 0]) }
        add("a mask −1", .targets) { () throws(E) -> Level in try Self.base(targets: [0, 0, -1, 0, 2, 7, 4, 0]) }
        add("a mask on the absent NE facet", .targets) { () throws(E) -> Level in
            try Self.base(targets: [0, 1, 3, 0, 2, 7, 4, 0])
        }
        add("a mask on the absent NW facet", .targets) { () throws(E) -> Level in
            try Self.base(targets: [0, 0, 3, 4, 2, 7, 4, 0])
        }
        add("all masks 0", .targets) { () throws(E) -> Level in try Self.base(targets: [0, 0, 0, 0, 0, 0, 0, 0]) }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 41", .budget) { () throws(E) -> Level in try Self.base(budget: 41) }
        add("the fixture with 3.1/3,2.1/5 as its start", .startSolved) { () throws(E) -> Level in
            try Self.base(sourceX: Self.solutionX, sourceY: Self.solutionY, aims: Self.solutionAims)
        }
        add("a solving start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(sourceX: Self.solutionX, sourceY: Self.solutionY, aims: Self.solutionAims,
                          certifiedImpossible: true)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.crystalRefusals() + Self.ruleRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g23." + refusalCase.code.rawValue, "\(refusalCase.label)")
            if error?.code == refusalCase.code { codes.insert(refusalCase.code) }
            count += 1
        }
        #expect(count >= 12, "at least one refusal per load-time code")
        var expected: Set<E.Code> = Set(E.Code.allCases)
        expected.remove(.encoding)
        #expect(expected.count == 12)
        #expect(codes == expected, "every load-time reason code (12) is exercised")
    }

    @Test func refusalDetailsNameTheValue() {
        let budget: E? = Self.refusal({ () throws(E) -> Level in try Self.base(budget: 41) })
        #expect(budget?.detail == "budget 41")
        let size: E? = Self.refusal({ () throws(E) -> Level in try Self.base(width: 11) })
        #expect(size?.detail == "size 11x4")
        let cut: E? = Self.refusal({ () throws(E) -> Level in try Self.base(cuts: [3, 0, 0, 0]) })
        #expect(cut?.detail == "cut 0 is 3")
        let side: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(width: 4, height: 4, cuts: [2, 2, 0, 0])
        })
        #expect(side?.detail == "a side of length 0")
        let aim: E? = Self.refusal({ () throws(E) -> Level in try Self.base(aims: [2, 8]) })
        #expect(aim?.detail == "s1 aim 8")
        let position: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sourceX: [5, 3], sourceY: [2, 1]) })
        #expect(position?.detail == "s0 at 5.2 not inside")
        let shared: E? = Self.refusal({ () throws(E) -> Level in try Self.base(sourceX: [3, 3], sourceY: [1, 1]) })
        #expect(shared?.detail == "s0 and s1 share a point")
        let frozen: E? = Self.refusal({ () throws(E) -> Level in try Self.base(locked: [0, 1]) })
        #expect(frozen?.detail == "every source locked")
        let absent: E? = Self.refusal({ () throws(E) -> Level in try Self.base(targets: [0, 1, 3, 0, 2, 7, 4, 0]) })
        #expect(absent?.detail == "facet 1 is absent")
        let solved: E? = Self.refusal({ () throws(E) -> Level in
            try Self.base(sourceX: Self.solutionX, sourceY: Self.solutionY, aims: Self.solutionAims)
        })
        #expect(solved?.detail == "start 3.1/3,2.1/5 solved")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins (one case per
    /// adjacent pair of the 12 load-time codes; each pair checked with the independent model, 2026-12-23).
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before size", .id) { () throws(E) -> Level in try Self.base(id: "Bad", width: 3) }
        add("size before cuts", .size) { () throws(E) -> Level in try Self.base(width: 3, cuts: [-1, 0, 0, 0]) }
        add("cuts before sources", .cuts) { () throws(E) -> Level in
            try Self.base(cuts: [-1, 0, 2, 2], sourceX: [], sourceY: [], aims: [])
        }
        add("sources before aims", .sources) { () throws(E) -> Level in
            try Self.base(sourceX: [1, 2, 3, 4, 2], sourceY: [2, 2, 2, 2, 3], aims: [9, 0, 0, 0, 0])
        }
        add("aims before positions", .aims) { () throws(E) -> Level in
            try Self.base(sourceX: [7, 3], sourceY: [2, 1], aims: [9, 5])
        }
        add("positions before collision", .positions) { () throws(E) -> Level in
            try Self.base(sourceX: [5, 5], sourceY: [2, 2])
        }
        add("collision before locked", .collision) { () throws(E) -> Level in
            try Self.base(sourceX: [3, 3], sourceY: [1, 1], locked: [0, 1])
        }
        add("locked before targets", .locked) { () throws(E) -> Level in
            try Self.base(locked: [0, 1], targets: [0, 0, 0, 0, 0, 0, 0, 0])
        }
        add("targets before budget", .targets) { () throws(E) -> Level in
            try Self.base(targets: [0, 0, 0, 0, 0, 0, 0, 0], budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(sourceX: Self.solutionX, sourceY: Self.solutionY, aims: Self.solutionAims, budget: 0)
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
        let largest: Level = try Self.base(width: 10, height: 10)
        #expect(largest.width == Level.maxSide && largest.height == Level.maxSide, "a 10 × 10 crystal")
        let thin: Level = try Self.base(width: 4, height: 4, cuts: [1, 2, 0, 0], sourceX: [2], sourceY: [2],
                                        aims: [0], targets: [1, 0, 0, 0, 0, 0, 0, 0])
        #expect(thin.width == Level.minSide && thin.height == Level.minSide, "a 4 × 4 crystal")
        #expect(thin.cuts == [1, 2, 0, 0], "a cut of min(W, H) − 2 and a side of length 1")
        var everyAim: [Int] = []
        for aim in 0..<Level.compassCount {
            let level: Level? = try? Self.base(aims: [aim, 5])
            if level != nil { everyAim.append(aim) }
        }
        #expect(everyAim == [0, 1, 2, 3, 4, 5, 6, 7], "every aim 0 … 7 loads")
        let mostLocked: Level = try Self.base(locked: [1])
        #expect(mostLocked.freeSources == [0], "n − 1 sources locked")
        let one: Level = try Self.base(budget: 1)
        let forty: Level = try Self.base(budget: 40)
        #expect(one.budget == 1 && forty.budget == Level.maxBudget, "budget 1 and 40")
        let flagged: Level = try Self.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible, "the flag is not checked at load (the pipeline certifies it)")
        let wide: Level = try F.wide()
        #expect(wide.sourceCount == Level.maxSources, "four sources")
        let solo: Level = try F.solo()
        #expect(solo.sourceCount == 1, "one source")
    }

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g23.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g23.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g23.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":6,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noLocked: String = text.replacingOccurrences(of: "\"locked\":[],", with: "")
        #expect(Self.decodeRefusal(noLocked)?.detail == "unreadable", "the locked list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":\"6\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nestedCuts: String = text.replacingOccurrences(of: "\"cuts\":[0,0,2,2]", with: "\"cuts\":[[0],[0],[2],[2]]")
        #expect(Self.decodeRefusal(nestedCuts)?.detail == "unreadable", "the cuts are a flat array")
        let budget: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\":41")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g23.budget", "decoding re-checks the rules")
        let onFacet: String = text.replacingOccurrences(of: "\"sourceX\":[3,3]", with: "\"sourceX\":[5,3]")
            .replacingOccurrences(of: "\"sourceY\":[3,1]", with: "\"sourceY\":[2,1]")
        #expect(Self.decodeRefusal(onFacet)?.reasonCode == "r3-g23.positions", "a source on the E facet")
        let absent: String = text.replacingOccurrences(of: "\"targets\":[0,0,3,0,2,7,4,0]",
                                                       with: "\"targets\":[0,1,3,0,2,7,4,0]")
        #expect(Self.decodeRefusal(absent)?.reasonCode == "r3-g23.targets", "a target on an absent facet")
        let solvedText: String = text.replacingOccurrences(of: "\"aims\":[2,5]", with: "\"aims\":[3,5]")
            .replacingOccurrences(of: "\"sourceX\":[3,3]", with: "\"sourceX\":[3,2]")
            .replacingOccurrences(of: "\"sourceY\":[3,1]", with: "\"sourceY\":[1,1]")
        #expect(Self.decodeRefusal(solvedText)?.reasonCode == "r3-g23.startSolved", "a solving start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":6", with: "\"budget\": 6")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g23.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":6,", with: "\"budget\":6,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"aims\":[2,5],\"budget\":6,",
                                                          with: "{\"budget\":6,\"aims\":[2,5],")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g23-fx-small\",",
                                                        with: "\"id\":\"r03-g23-fx-small\",\"sourceCount\":2,")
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
        let opposite: Level = try F.cxOpposite()
        #expect(try Level.decode(Data(Self.oppositeText.utf8)) == opposite, "a certified level round-trips")
        let locked: Level = try F.locked()
        #expect(try Level.decode(Data(Self.lockedText.utf8)) == locked, "a level with a locked source round-trips")
    }

    // MARK: Fixture helpers

    @Test func variantRevalidatesTheCopy() throws {
        let small: Level = try F.fxSmall()
        let same: Level = try F.variant(small)
        #expect(same == small, "no replacement gives the level itself")
        let opposite: Level = try F.cxOpposite()
        let open: Level = try F.variant(opposite, targets: [2, 0, 4, 0, 0, 0, 0, 1], start: F.setting("2.1/0"))
        #expect(!open.certifiedImpossible && open.targets == [2, 0, 4, 0, 0, 0, 0, 1], "the certified flag is cleared")
        #expect(open.startSetting.line == "2.1/0" && open.id == opposite.id && open.budget == opposite.budget)
        let solution: AuroraGeodeSetting = F.setting("3.1/3,2.1/5")
        #expect(solution.line == "3.1/3,2.1/5", "a parsed line prints back")
        let solvedStart: E? = Self.refusal({ () throws(E) -> Level in try F.variant(small, start: solution) })
        #expect(solvedStart?.code == .startSolved, "a solving start is refused")
        let absent: E? = Self.refusal({ () throws(E) -> Level in
            try F.variant(small, targets: [0, 1, 0, 0, 0, 0, 0, 0])
        })
        #expect(absent?.code == .targets, "a target on an absent facet is refused")
        let bad: AuroraGeodeSetting = F.setting("x.1/2")
        #expect(bad.sources.count == 1 && bad.sources[0].x == -1, "an unreadable number reads as −1")
    }

    @Test func settingEnumerationCountsAndOrder() throws {
        let small: Level = try F.fxSmall()
        let settings: [AuroraGeodeSetting] = F.allSettings(small)
        #expect(settings.count == 5_760, "8 · 10 · 8 · 9 settings without a shared point")
        let withShared: [AuroraGeodeSetting] = F.allSettings(small, collisions: true)
        #expect(withShared.count == 6_400, "8 · 10 · 8 · 10 with shared points")
        #expect(withShared.first?.line == "2.1/0,2.1/0", "the first: both sources aim 0 at the first interior point")
        #expect(withShared.last?.line == "4.3/7,4.3/7", "the last: both aim 7 at the last interior point")
        #expect(Set(settings).count == settings.count, "no repeat")
        let locked: Level = try F.locked()
        let lockedSettings: [AuroraGeodeSetting] = F.allSettings(locked)
        #expect(lockedSettings.count == 144, "8 · (19 − 1): source 0 stays locked")
        var keepsLocked: Bool = true
        for setting in lockedSettings where setting.sources[0] != locked.startSetting.sources[0] { keepsLocked = false }
        #expect(keepsLocked, "the locked source keeps its stored values")
        let wide: Level = try F.wide()
        #expect(F.allSettings(wide).isEmpty, "four free sources are not enumerated")
        var first: AuroraGeodeLCG = AuroraGeodeLCG(seed: 1)
        var second: AuroraGeodeLCG = AuroraGeodeLCG(seed: 1)
        var same: Bool = true
        for _ in 0..<20 {
            let left: Int = first.next(73)
            let right: Int = second.next(73)
            if left != right { same = false }
        }
        #expect(same, "the sequence is deterministic")
    }
}
