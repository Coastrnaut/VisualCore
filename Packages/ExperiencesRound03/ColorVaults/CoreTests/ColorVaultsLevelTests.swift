// ColorVaultsLevelTests — feature R03-G16-01 T-R03G1601-008 (FR-R03G1601-001 … 003; SC-R03G1601-001, 002;
// data-model.md). The level ranges, the ten fixed levels of `VaultFixtures` (2 … 12 chambers, depth 1 … 3, 1 … 4
// turnable gates) that round-trip byte for byte with pinned fingerprints, the canonical stored form (sorted keys, no
// whitespace, flat integer lists, one LF), the derived turnable gates, start setting, setting counts, tree and targets,
// at least one refusal per `r3-g16.*` reason code in the validation order of data-model.md, the accepted edges and the
// decode refusals for unreadable, newer-version, mistyped and non-canonical bytes.
//
// Predictions of the independent model (outside the repository, 2026-12-23): the fixture's turnable gates 2, 3, 4 and
// its 1,728 settings (12 for each counterexample, 20,736 for r03-g16-quad); the fingerprints are the SHA-256 of the
// canonical bytes, predicted for the ten levels in order: f3d2fc99…49e2fea4 (fx-small), c39e5c1d…7fde9707 (cx-clash),
// b34b929d…cd6011f6 (cx-shade), 12a59750…cfd9fc7ed (cx-nest), 75cc72e6…5c046f92 (duo), 565a1d1a…a43e8d6a (dozen),
// fb793786…1c503a7e (quad), 100cb5ae…ebd81b719 (deep), 4fae05e6…c3af405d9 (twin), 1589057d…6661f1ba (fan) — the lead
// compares the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed value and fails; the lead pins the value after
// two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsLevelTests {
    typealias Level = ColorVaultsLevel
    typealias E = ColorVaultsError
    typealias F = VaultFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned fingerprints of ``VaultFixtures/fixtures()``, in order. "RECORD" until the lead pins the values
    /// printed by two agreeing host runs; a "RECORD" pin fails.
    static let pinnedFingerprints: [String] = [
        "f3d2fc99498f2792d880a8101816aed37993ad6d4a0a9360633ea28b49e2fea4", // r03-g16-fx-small
        "c39e5c1d1ae2e8d7669f29741c695448b5f51476ad5f30aad75e3b387fde9707", // r03-g16-cx-clash
        "b34b929d65dd15680d01cb0a7ba5b3cca4947b99861818ceb1d8ed39cd6011f6", // r03-g16-cx-shade
        "12a59750edccbac90be543e0d08f46f96486afd75728f44621ba379cfd9fc7ed", // r03-g16-cx-nest
        "75cc72e6af8b3b78e7dd2be0108e53162c3c56e0e4777f624a980f9c5f046f92", // r03-g16-duo
        "565a1d1a0e1f3523e387b648161f2ee89f1e47f744e72e10d5ec246ad43e8d6a", // r03-g16-dozen
        "fb79378668c169a3d77ccfc55598a937933da2e1b0a53a58ea2580561c503a7e", // r03-g16-quad
        "100cb5aeebb6f58e5a3bcd82b7c68840653158182847adde0f822e9ebd81b719", // r03-g16-deep
        "4fae05e628d2abc907d681a33d122e583147c31009870e3fe8d8c20c3af405d9", // r03-g16-twin
        "1589057dbc1a7a263b1b6b38dce189c675afc1e89799f80ff42edb1e6661f1ba", // r03-g16-fan
    ]

    // MARK: Refusal helpers

    /// The fixture r03-g16-fx-small (id "r03-g16-base") with the given arguments replaced.
    static func base(version: Int = 1, id: String = "r03-g16-base", parents: [Int] = [-1, 0, 0, 1, 3, 3, 3],
                     source: Int = 9, shifts: [Int] = [0, 9, 5, 11, 8, 11, 1],
                     filterStarts: [Int] = [0, 2, 5, 5, 5, 1, 4], filterWidths: [Int] = [0, 4, 0, 0, 2, 2, 4],
                     pinned: [Int] = [1, 5, 6], targets: [Int] = [-1, -1, 0, 2, 10, 12, 3], budget: Int = 10,
                     certifiedImpossible: Bool = false) throws(E) -> Level {
        try Level(version: version, id: id, parents: parents, source: source, shifts: shifts,
                  filterStarts: filterStarts, filterWidths: filterWidths, pinned: pinned, targets: targets,
                  budget: budget, certifiedImpossible: certifiedImpossible)
    }

    /// A level of `count` chambers: a chain of three under each of the outer vault's first chambers where possible
    /// (parent of chamber k is (k − 1) / 3), every gate clear at shift 1, gate 1 turnable, chamber 1's target hue 0.
    static func sized(_ count: Int) throws(E) -> Level {
        var parents: [Int] = []
        var shifts: [Int] = []
        var targets: [Int] = []
        for chamber in 0..<count {
            parents.append(chamber == 0 ? -1 : (chamber - 1) / 3)
            shifts.append(chamber == 0 ? 0 : 1)
            targets.append(chamber == 1 ? 0 : -1)
        }
        var pinned: [Int] = []
        for chamber in 2..<max(count, 2) { pinned.append(chamber) }
        let zeros: [Int] = Array(repeating: 0, count: count)
        return try Level(id: "r03-g16-sized", parents: parents, source: 0, shifts: shifts, filterStarts: zeros,
                         filterWidths: zeros, pinned: pinned, targets: targets, budget: 6)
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
        #expect(Level.minChambers == 2 && Level.maxChambers == 12 && Level.maxDepth == 3 && Level.maxChildren == 3)
        #expect(Level.maxTurnable == 4 && Level.maxFilterWidth == 6 && Level.maxBudget == 60)
        #expect(Level.darkTarget == 12 && Level.noTarget == -1 && Level.digestLimit == 4_096)
        let error: E = E(.nesting, detail: "chamber 5 depth 4")
        #expect(error.reasonCode == "r3-g16.nesting" && error.detail == "chamber 5 depth 4", "prefixed")
        let coded: any ReasonCodedError = error
        #expect(coded.reasonCode == "r3-g16.nesting", "the error conforms to ReasonCodedError")
        #expect(E.Code.allCases.count == 12, "11 load-time codes and encoding")
        var names: [String] = []
        for code in E.Code.allCases { names.append(code.rawValue) }
        #expect(names == ["version", "id", "chambers", "nesting", "source", "shift", "filter", "pinned", "targets",
                          "budget", "startSolved", "encoding"])
    }

    @Test func targetsReadTheirStoredValues() throws {
        #expect(VaultTarget(stored: -1) == VaultTarget.none)
        #expect(VaultTarget(stored: 12) == .dark)
        #expect(VaultTarget(stored: -2) == nil && VaultTarget(stored: 13) == nil, "outside −1 … 12")
        for stored in -1...12 {
            #expect(VaultTarget(stored: stored)?.stored == stored, "stored \(stored) round-trips")
        }
        for hue in 0..<12 {
            guard let step = HueStep(hue) else {
                Issue.record("hue \(hue)")
                continue
            }
            #expect(VaultTarget(stored: hue) == .hue(step), "hue \(hue)")
        }
        let small: Level = try F.fxSmall()
        let expected: [VaultTarget?] = [VaultTarget.none, VaultTarget.none, VaultTarget(stored: 0),
                                        VaultTarget(stored: 2), VaultTarget(stored: 10), .dark,
                                        VaultTarget(stored: 3)]
        for chamber in 0..<7 {
            #expect(small.target(of: chamber) == expected[chamber], "fixture chamber \(chamber)")
        }
        #expect(small.target(of: 7) == VaultTarget.none && small.target(of: -1) == VaultTarget.none, "outside")
    }

    // MARK: Derived values

    @Test func turnableGatesSettingsAndCounts() throws {
        let levels: [Level] = try F.fixtures()
        #expect(levels.count == F.ids.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(level.id == F.ids[index])
            #expect(level.turnableGates == F.turnable[index], "\(level.id) turnable gates")
            #expect(level.turnableGates == F.plainTurnable(level), "\(level.id) turnable gates, plain")
            #expect(level.settingCount == F.settingCounts[index], "\(level.id) settings")
            #expect(level.chamberCount == level.parents.count, "\(level.id) chambers")
            let start: VaultSetting = VaultSetting(shifts: level.shifts)
            #expect(level.startSetting == start, "\(level.id) start")
            #expect(level.startSetting.line == F.plainLine(start), "\(level.id) start line")
        }
        let small: Level = levels[0]
        #expect(small.turnableGates == [2, 3, 4])
        #expect(small.settingCount == 1_728, "12³")
        #expect(small.startSetting.line == "9,5,11,8,11,1")
        #expect(F.fxSolution.line == "9,3,8,8,11,1")
        for index in 1...3 {
            #expect(levels[index].settingCount == 12 && levels[index].turnableGates.count == 1, "\(levels[index].id)")
        }
        let quad: Level = try F.quad()
        #expect(quad.turnableGates == [1, 2, 4, 5] && quad.settingCount == 20_736, "four turnable gates")
        #expect(levels[1].certifiedImpossible, "only cx-clash carries the flag")
        for index in 0..<levels.count where index != 1 {
            #expect(!levels[index].certifiedImpossible, "\(levels[index].id) is not flagged")
        }
        #expect(VaultSetting(shifts: [0]).line == "" && VaultSetting(shifts: []).line == "", "no gate, empty line")
        var chamberCounts: Set<Int> = []
        var turnableCounts: Set<Int> = []
        var depths: Set<Int> = []
        for level in levels {
            chamberCounts.insert(level.chamberCount)
            turnableCounts.insert(level.turnableGates.count)
            var deepest: Int = 0
            for chamber in 0..<level.chamberCount { deepest = max(deepest, level.tree.depth(of: chamber)) }
            depths.insert(deepest)
        }
        #expect(chamberCounts.contains(2) && chamberCounts.contains(12), "2 … 12 chambers")
        #expect(turnableCounts == [1, 2, 3, 4], "1 … 4 turnable gates")
        #expect(depths == [1, 2, 3], "depths 1 … 3")
    }

    @Test func treeFollowsTheParents() throws {
        let small: Level = try F.fxSmall()
        let tree: DriveTree = small.tree
        #expect(tree.count == 7)
        #expect(tree.parents == [nil, 0, 0, 1, 3, 3, 3])
        #expect(tree.signs == [1, 1, 1, 1, 1, 1, 1], "every sign +1")
        var depths: [Int] = []
        for chamber in 0..<7 { depths.append(tree.depth(of: chamber)) }
        #expect(depths == [0, 1, 1, 2, 3, 3, 3], "the fixture's depths")
        #expect(tree.followers(of: 3) == [4, 5, 6] && tree.followers(of: 1) == [3, 4, 5, 6])
        let dozen: Level = try F.dozen()
        var held: [Int] = Array(repeating: 0, count: 12)
        for chamber in 1..<12 { held[dozen.parents[chamber]] += 1 }
        #expect(Array(held[0..<4]) == [3, 3, 3, 2], "the outer vault holds 3; they hold 3, 3 and 2")
        var dozenDepth: Int = 0
        for chamber in 0..<12 { dozenDepth = max(dozenDepth, dozen.tree.depth(of: chamber)) }
        #expect(dozen.chamberCount == 12 && dozenDepth == 2)
        let deep: Level = try F.deep()
        #expect(deep.tree.depth(of: 3) == 3, "a chain of depth 3")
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

    /// The canonical text of r03-g16-fx-small.
    static let smallText: String = "{\"budget\":10,\"certifiedImpossible\":false,"
        + "\"filterStarts\":[0,2,5,5,5,1,4],\"filterWidths\":[0,4,0,0,2,2,4],\"id\":\"r03-g16-fx-small\","
        + "\"parents\":[-1,0,0,1,3,3,3],\"pinned\":[1,5,6],\"shifts\":[0,9,5,11,8,11,1],\"source\":9,"
        + "\"targets\":[-1,-1,0,2,10,12,3],\"version\":1}\n"

    /// The canonical text of r03-g16-duo (two chambers, nothing pinned).
    static let duoText: String = "{\"budget\":6,\"certifiedImpossible\":false,\"filterStarts\":[0,0],"
        + "\"filterWidths\":[0,3],\"id\":\"r03-g16-duo\",\"parents\":[-1,0],\"pinned\":[],\"shifts\":[0,7],"
        + "\"source\":4,\"targets\":[-1,6],\"version\":1}\n"

    @Test func storedFormIsSortedCompactJSON() throws {
        let level: Level = try F.fxSmall()
        let text: String = String(decoding: level.canonicalData(), as: UTF8.self)
        #expect(text == Self.smallText)
        #expect(try Level.decode(Data(Self.smallText.utf8)) == level)
        #expect(level.fingerprint == StableHash.sha256Hex(Array(Self.smallText.utf8)), "SHA-256 of the stored bytes")
        let duo: Level = try F.duo()
        #expect(String(decoding: duo.canonicalData(), as: UTF8.self) == Self.duoText)
        let flagged: String = String(decoding: try F.cxClash().canonicalData(), as: UTF8.self)
        #expect(flagged.contains("\"certifiedImpossible\":true") && flagged.contains("\"pinned\":[1,2,4]"))
        let setting: Data = try CanonicalJSON.data(F.fxSolution)
        #expect(String(decoding: setting, as: UTF8.self) == "{\"shifts\":[0,9,3,8,8,11,1]}\n",
                "a setting encodes as its shift list")
        let back: VaultSetting = try JSONDecoder().decode(VaultSetting.self, from: setting)
        #expect(back == F.fxSolution)
    }

    // MARK: Refusals

    /// The refusals of the version, id, chamber, nesting, source and shift codes, each with a single bad value.
    static func shapeRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version 2", .version) { () throws(E) -> Level in try Self.base(version: 2) }
        add("version 0", .version) { () throws(E) -> Level in try Self.base(version: 0) }
        add("an id that is not a slug", .id) { () throws(E) -> Level in try Self.base(id: "Bad Id") }
        add("an id of 33", .id) { () throws(E) -> Level in try Self.base(id: String(repeating: "a", count: 33)) }
        add("an empty id", .id) { () throws(E) -> Level in try Self.base(id: "") }
        add("1 chamber", .chambers) { () throws(E) -> Level in
            try Self.base(parents: [-1], shifts: [0], filterStarts: [0], filterWidths: [0], pinned: [], targets: [-1])
        }
        add("13 chambers", .chambers) { () throws(E) -> Level in try Self.sized(13) }
        add("too few shifts", .chambers) { () throws(E) -> Level in try Self.base(shifts: [0, 9, 5, 11, 8, 11]) }
        add("too many targets", .chambers) { () throws(E) -> Level in
            try Self.base(targets: [-1, -1, 0, 2, 10, 12, 3, -1])
        }
        add("too few filter widths", .chambers) { () throws(E) -> Level in
            try Self.base(filterWidths: [0, 4, 0, 0, 2, 2])
        }
        add("parent 0 is not −1", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [0, 0, 0, 1, 3, 3, 3])
        }
        add("a parent equal to its chamber", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [-1, 0, 2, 1, 3, 3, 3])
        }
        add("a parent after its chamber", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [-1, 0, 3, 1, 3, 3, 3])
        }
        add("a negative parent", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [-1, -1, 0, 1, 3, 3, 3])
        }
        add("depth 4", .nesting) { () throws(E) -> Level in try Self.base(parents: [-1, 0, 0, 1, 3, 4, 3]) }
        add("four chambers in the outer vault", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [-1, 0, 0, 0, 0, 3, 3])
        }
        add("source −1", .source) { () throws(E) -> Level in try Self.base(source: -1) }
        add("source 12", .source) { () throws(E) -> Level in try Self.base(source: 12) }
        add("shift 12", .shift) { () throws(E) -> Level in try Self.base(shifts: [0, 9, 5, 12, 8, 11, 1]) }
        add("shift −1", .shift) { () throws(E) -> Level in try Self.base(shifts: [0, 9, 5, 11, -1, 11, 1]) }
        add("a shift on chamber 0", .shift) { () throws(E) -> Level in
            try Self.base(shifts: [1, 9, 5, 11, 8, 11, 1])
        }
        return cases
    }

    /// The refusals of the filter, pinned, target, budget and start codes, each with a single bad value.
    static func gateRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("filter start 12", .filter) { () throws(E) -> Level in
            try Self.base(filterStarts: [0, 2, 5, 12, 5, 1, 4])
        }
        add("filter start −1", .filter) { () throws(E) -> Level in
            try Self.base(filterStarts: [0, 2, -1, 5, 5, 1, 4])
        }
        add("filter width 7", .filter) { () throws(E) -> Level in
            try Self.base(filterWidths: [0, 4, 0, 0, 7, 2, 4])
        }
        add("filter width −1", .filter) { () throws(E) -> Level in
            try Self.base(filterWidths: [0, 4, 0, -1, 2, 2, 4])
        }
        add("a filter start on chamber 0", .filter) { () throws(E) -> Level in
            try Self.base(filterStarts: [1, 2, 5, 5, 5, 1, 4])
        }
        add("a filter width on chamber 0", .filter) { () throws(E) -> Level in
            try Self.base(filterWidths: [1, 4, 0, 0, 2, 2, 4])
        }
        add("pinned unsorted", .pinned) { () throws(E) -> Level in try Self.base(pinned: [5, 1, 6]) }
        add("pinned repeated", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 5, 5, 6]) }
        add("pinned chamber 0", .pinned) { () throws(E) -> Level in try Self.base(pinned: [0, 5, 6]) }
        add("pinned chamber n", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 5, 7]) }
        add("every gate pinned", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1, 2, 3, 4, 5, 6]) }
        add("five turnable gates", .pinned) { () throws(E) -> Level in try Self.base(pinned: [1]) }
        add("target 13", .targets) { () throws(E) -> Level in try Self.base(targets: [-1, -1, 0, 2, 13, 12, 3]) }
        add("target −2", .targets) { () throws(E) -> Level in try Self.base(targets: [-1, -2, 0, 2, 10, 12, 3]) }
        add("a target on chamber 0", .targets) { () throws(E) -> Level in
            try Self.base(targets: [0, -1, 0, 2, 10, 12, 3])
        }
        add("a dark target on chamber 0", .targets) { () throws(E) -> Level in
            try Self.base(targets: [12, -1, 0, 2, 10, 12, 3])
        }
        add("no target", .targets) { () throws(E) -> Level in
            try Self.base(targets: [-1, -1, -1, -1, -1, -1, -1])
        }
        add("budget 0", .budget) { () throws(E) -> Level in try Self.base(budget: 0) }
        add("budget 61", .budget) { () throws(E) -> Level in try Self.base(budget: 61) }
        add("a start that already solves", .startSolved) { () throws(E) -> Level in
            try Self.base(shifts: [0, 9, 3, 8, 8, 11, 1])
        }
        add("a solved start on a certified level", .startSolved) { () throws(E) -> Level in
            try Self.base(shifts: [0, 9, 3, 8, 8, 11, 1], certifiedImpossible: true)
        }
        add("duo starting at shift 2", .startSolved) { () throws(E) -> Level in
            try Level(id: "r03-g16-duo", parents: [-1, 0], source: 4, shifts: [0, 2], filterStarts: [0, 0],
                      filterWidths: [0, 3], pinned: [], targets: [-1, 6], budget: 6)
        }
        return cases
    }

    @Test func everyReasonCodeIsRefused() {
        var codes: Set<E.Code> = []
        var count: Int = 0
        let cases: [Refusal] = Self.shapeRefusals() + Self.gateRefusals()
        for refusalCase in cases {
            let error: E? = Self.refusal(refusalCase.build)
            #expect(error?.code == refusalCase.code,
                    "\(refusalCase.label): \(error?.reasonCode ?? "accepted") \(error?.detail ?? "")")
            #expect(error?.reasonCode == "r3-g16." + refusalCase.code.rawValue, "\(refusalCase.label)")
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
        let five: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pinned: [1]) })
        #expect(five?.detail == "turnable gates 5")
        let none: E? = Self.refusal({ () throws(E) -> Level in try Self.base(pinned: [1, 2, 3, 4, 5, 6]) })
        #expect(none?.detail == "turnable gates 0")
        let depth: E? = Self.refusal({ () throws(E) -> Level in try Self.base(parents: [-1, 0, 0, 1, 3, 4, 3]) })
        #expect(depth?.detail == "chamber 5 depth 4")
        let crowded: E? = Self.refusal({ () throws(E) -> Level in try Self.base(parents: [-1, 0, 0, 0, 0, 3, 3]) })
        #expect(crowded?.detail == "chamber 0 holds 4")
        let thirteen: E? = Self.refusal({ () throws(E) -> Level in try Self.sized(13) })
        #expect(thirteen?.detail == "chambers 13")
        let outer: E? = Self.refusal({ () throws(E) -> Level in try Self.base(targets: [0, -1, 0, 2, 10, 12, 3]) })
        #expect(outer?.detail == "target on chamber 0")
        let solved: E? = Self.refusal({ () throws(E) -> Level in try Self.base(shifts: [0, 9, 3, 8, 8, 11, 1]) })
        #expect(solved?.detail == "start 9,3,8,8,11,1 solves")
    }

    /// Cases with two or more bad values: the first in the validation order of data-model.md wins.
    static func orderRefusals() -> [Refusal] {
        var cases: [Refusal] = []
        func add(_ label: String, _ code: E.Code, _ build: @escaping () throws(E) -> Level) {
            cases.append(Refusal(label: label, code: code, build: build))
        }
        add("version before id", .version) { () throws(E) -> Level in try Self.base(version: 2, id: "Bad") }
        add("id before chambers", .id) { () throws(E) -> Level in
            try Self.base(id: "Bad", shifts: [0, 9, 5, 11, 8, 11])
        }
        add("chambers before nesting", .chambers) { () throws(E) -> Level in
            try Self.base(parents: [0, 0, 0, 1, 3, 3, 3], shifts: [0, 9, 5, 11, 8, 11])
        }
        add("nesting before source", .nesting) { () throws(E) -> Level in
            try Self.base(parents: [-1, 0, 0, 1, 3, 4, 3], source: 12)
        }
        add("source before shift", .source) { () throws(E) -> Level in
            try Self.base(source: 12, shifts: [0, 9, 5, 12, 8, 11, 1])
        }
        add("shift before filter", .shift) { () throws(E) -> Level in
            try Self.base(shifts: [0, 9, 5, 12, 8, 11, 1], filterWidths: [0, 4, 0, 0, 7, 2, 4])
        }
        add("filter before pinned", .filter) { () throws(E) -> Level in
            try Self.base(filterWidths: [0, 4, 0, 0, 7, 2, 4], pinned: [])
        }
        add("pinned before targets", .pinned) { () throws(E) -> Level in
            try Self.base(pinned: [1], targets: [0, -1, 0, 2, 10, 12, 3])
        }
        add("targets before budget", .targets) { () throws(E) -> Level in
            try Self.base(targets: [-1, -1, -1, -1, -1, -1, -1], budget: 0)
        }
        add("budget before startSolved", .budget) { () throws(E) -> Level in
            try Self.base(shifts: [0, 9, 3, 8, 8, 11, 1], budget: 61)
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
        let wide: Level = try Self.base(filterWidths: [0, 4, 0, 0, 6, 2, 4])
        #expect(wide.filterWidths[4] == 6, "a filter of width 6")
        let late: Level = try Self.base(filterStarts: [0, 2, 5, 11, 5, 1, 4])
        #expect(late.filterStarts[3] == 11, "a filter start of 11")
        let low: Level = try Self.base(source: 0)
        let high: Level = try Self.base(source: 11)
        #expect(low.source == 0 && high.source == 11, "source 0 and 11")
        let shifts: Level = try Self.base(shifts: [0, 9, 0, 11, 8, 11, 1])
        #expect(shifts.shifts[2] == 0, "a gate at shift 0")
        let twelve: Level = try Self.sized(12)
        #expect(twelve.chamberCount == 12 && twelve.turnableGates == [1], "12 chambers")
        let two: Level = try Self.sized(2)
        #expect(two.chamberCount == 2 && two.pinned.isEmpty, "2 chambers, nothing pinned")
        let fourTurnable: Level = try Self.base(pinned: [1, 5])
        #expect(fourTurnable.turnableGates == [2, 3, 4, 6] && fourTurnable.settingCount == 20_736, "4 turnable gates")
        let darkOnly: Level = try Self.base(targets: [-1, -1, -1, -1, -1, 12, -1])
        #expect(darkOnly.target(of: 5) == .dark, "a level whose only target is dark (chamber 5 starts lit)")
        let duo: Level = try F.duo()
        #expect(duo.chamberCount == 2 && duo.turnableGates == [1], "one free gate")
        let deep: Level = try F.deep()
        #expect(deep.parents == [-1, 0, 1, 2], "a chain of depth 3")
        let dozen: Level = try F.dozen()
        #expect(Field.walls(dozen).count == 21, "12 chambers split 3, 3, 3, 2 have 21 walls")
    }

    typealias Field = ColorVaultsField

    // MARK: Decoding

    @Test func decodeRefusesEveryNonCanonicalOrUnknownForm() throws {
        let text: String = Self.smallText
        #expect(Self.decodeRefusal(text) == nil, "the canonical form decodes")
        let unreadable: E? = Self.decodeRefusal("not json")
        #expect(unreadable?.reasonCode == "r3-g16.encoding" && unreadable?.detail == "unreadable")
        #expect(Self.decodeRefusal("")?.detail == "unreadable")
        let newer: String = text.replacingOccurrences(of: "\"version\":1", with: "\"version\":2")
        #expect(Self.decodeRefusal(newer)?.reasonCode == "r3-g16.version")
        let newerWithoutBudget: String = newer.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(newerWithoutBudget)?.reasonCode == "r3-g16.version", "the version is read first")
        let noBudget: String = text.replacingOccurrences(of: "\"budget\":10,", with: "")
        #expect(Self.decodeRefusal(noBudget)?.detail == "unreadable", "a missing field")
        let noPinned: String = text.replacingOccurrences(of: "\"pinned\":[1,5,6],", with: "")
        #expect(Self.decodeRefusal(noPinned)?.detail == "unreadable", "the pinned list is always stored")
        let stringBudget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":\"10\"")
        #expect(Self.decodeRefusal(stringBudget)?.detail == "unreadable", "a mistyped field")
        let nullParent: String = text.replacingOccurrences(of: "\"parents\":[-1,", with: "\"parents\":[null,")
        #expect(Self.decodeRefusal(nullParent)?.detail == "unreadable", "the outer vault's parent is stored as −1")
        let budget: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\":61")
        #expect(Self.decodeRefusal(budget)?.reasonCode == "r3-g16.budget", "decoding re-checks the rules")
        let deep: String = text.replacingOccurrences(of: "\"parents\":[-1,0,0,1,3,3,3]",
                                                     with: "\"parents\":[-1,0,0,1,3,4,3]")
        #expect(Self.decodeRefusal(deep)?.reasonCode == "r3-g16.nesting", "a chamber at depth 4")
        let width: String = text.replacingOccurrences(of: "\"filterWidths\":[0,4,", with: "\"filterWidths\":[0,7,")
        #expect(Self.decodeRefusal(width)?.reasonCode == "r3-g16.filter")
        let solved: String = text.replacingOccurrences(of: "\"shifts\":[0,9,5,11,8,11,1]",
                                                       with: "\"shifts\":[0,9,3,8,8,11,1]")
        #expect(Self.decodeRefusal(solved)?.reasonCode == "r3-g16.startSolved", "a solved start")
        let spaced: String = text.replacingOccurrences(of: "\"budget\":10", with: "\"budget\": 10")
        let noncanonical: E? = Self.decodeRefusal(spaced)
        #expect(noncanonical?.reasonCode == "r3-g16.encoding" && noncanonical?.detail == "noncanonical", "whitespace")
        let noLineFeed: String = String(text.dropLast())
        #expect(Self.decodeRefusal(noLineFeed)?.detail == "noncanonical", "no final LF")
        let crlf: String = String(text.dropLast()) + "\r\n"
        #expect(Self.decodeRefusal(crlf)?.detail == "noncanonical", "a CR LF ending")
        let extra: String = text.replacingOccurrences(of: "\"budget\":10,", with: "\"budget\":10,\"bonus\":1,")
        #expect(Self.decodeRefusal(extra)?.detail == "noncanonical", "an unknown key")
        let reordered: String = text.replacingOccurrences(of: "{\"budget\":10,\"certifiedImpossible\":false,",
                                                          with: "{\"certifiedImpossible\":false,\"budget\":10,")
        #expect(Self.decodeRefusal(reordered)?.detail == "noncanonical", "unsorted keys")
        let derived: String = text.replacingOccurrences(of: "\"id\":\"r03-g16-fx-small\",",
                                                        with: "\"id\":\"r03-g16-fx-small\",\"settingCount\":1728,")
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
        let clash: Level = try F.cxClash()
        #expect(try Level.decode(clash.canonicalData()) == clash)
        let shade: Level = try F.cxShade()
        #expect(clash.fingerprint != shade.fingerprint)
    }
}
