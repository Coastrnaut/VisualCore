// CurriculumHelpersTests — feature R03-G05-03 T-R03G0503-003 (clarification 5; research D1; plan amendment A3). The
// curriculum helpers lifted from the earlier games: `CurriculumText.levelID` gives the same ids as the earlier games'
// `levelID` and `String(format: "<prefix>-%03d")`, `isWithin` is range containment, `resourceData` reads
// "<name>.json" from a bundle (a temporary directory opened with `Bundle(path:)`, since this test target has no
// bundled resource) and is nil for a missing or unreadable entry, and `LevelVarietyPlanner.planCurriculum` equals
// `plan` over seeds derive(seed, i) and bands i / perBand, and `SeededRandom.partialShuffle` is the front Fisher–Yates
// pass the round-three compilers used. Test data uses explicit types and plain loops (CI
// type-check rule).
import Foundation
import Testing
import VisualCoreSimulation

@Suite("CurriculumHelpers")
struct CurriculumHelpersTests {
    @Test("levelID pads index + 1 to at least three digits")
    func levelIDVectors() {
        #expect(CurriculumText.levelID(prefix: "cas", index: 0) == "cas-001")
        #expect(CurriculumText.levelID(prefix: "cas", index: 8) == "cas-009")
        #expect(CurriculumText.levelID(prefix: "cas", index: 9) == "cas-010")
        #expect(CurriculumText.levelID(prefix: "cas", index: 99) == "cas-100")
        #expect(CurriculumText.levelID(prefix: "cas", index: 998) == "cas-999")
        #expect(CurriculumText.levelID(prefix: "cas", index: 999) == "cas-1000")
        #expect(CurriculumText.levelID(prefix: "rc", index: 0) == "rc-001")
        #expect(CurriculumText.levelID(prefix: "ps", index: 41) == "ps-042")
        #expect(CurriculumText.levelID(prefix: "ha", index: 99) == "ha-100")
        #expect(CurriculumText.levelID(prefix: "hh", index: 4) == "hh-005")
    }

    @Test("levelID matches the earlier games' format for the first 100 levels")
    func levelIDMatchesFormat() {
        let prefixes: [String] = ["hh", "rc", "ps", "ha", "cas"]
        for prefix in prefixes {
            for i in 0..<100 {
                let expected: String = prefix + "-" + String(format: "%03d", i + 1)
                #expect(CurriculumText.levelID(prefix: prefix, index: i) == expected, "\(prefix) \(i)")
            }
        }
        for i in 0..<100 {
            let expected: String = String(format: "hh-%03d", i + 1)
            #expect(CurriculumText.levelID(prefix: "hh", index: i) == expected, "\(i)")
        }
    }

    @Test("isWithin is true for equal and inner ranges")
    func isWithinAccepts() {
        #expect(CurriculumText.isWithin(1...5, 1...5))
        #expect(CurriculumText.isWithin(2...4, 1...5))
        #expect(CurriculumText.isWithin(1...1, 1...5))
        #expect(CurriculumText.isWithin(5...5, 1...5))
        #expect(CurriculumText.isWithin(-3...0, -3...0))
    }

    @Test("isWithin is false when either end leaves the bounds")
    func isWithinRefuses() {
        #expect(!CurriculumText.isWithin(0...5, 1...5))
        #expect(!CurriculumText.isWithin(1...6, 1...5))
        #expect(!CurriculumText.isWithin(0...6, 1...5))
        #expect(!CurriculumText.isWithin(6...7, 1...5))
        #expect(!CurriculumText.isWithin(-1...(-1), 0...5))
    }

    @Test("resourceData reads the bytes of <name>.json from a bundle")
    func resourceDataReads() throws {
        let directory: URL = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let bytes: Data = Data("{\"levels\":[1,2,3]}\n".utf8)
        try bytes.write(to: directory.appendingPathComponent("curriculum.json"))
        let bundle: Bundle = try #require(Bundle(path: directory.path))
        #expect(CurriculumText.resourceData(bundle: bundle, name: "curriculum") == bytes)
    }

    @Test("resourceData is nil for a missing name")
    func resourceDataMissing() throws {
        let directory: URL = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data("{}".utf8).write(to: directory.appendingPathComponent("present.json"))
        let bundle: Bundle = try #require(Bundle(path: directory.path))
        #expect(CurriculumText.resourceData(bundle: bundle, name: "absent") == nil)
        #expect(CurriculumText.resourceData(bundle: bundle, name: "present.json") == nil)
    }

    @Test("resourceData is nil for an unreadable entry (a directory named <name>.json)")
    func resourceDataUnreadable() throws {
        let directory: URL = try Self.makeDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let entry: URL = directory.appendingPathComponent("folder.json")
        try FileManager.default.createDirectory(at: entry, withIntermediateDirectories: false)
        let bundle: Bundle = try #require(Bundle(path: directory.path))
        #expect(CurriculumText.resourceData(bundle: bundle, name: "folder") == nil)
    }

    @Test("planCurriculum equals plan over derive(seed, i) and i / perBand")
    func planCurriculumMatchesPlan() throws {
        let spec: VarietySpec = try Self.spec()
        let seeds: [UInt64] = [0, 1, UInt64.max]
        let bandCount: Int = 5
        let perBand: Int = 20
        for seed in seeds {
            var levelSeeds: [UInt64] = []
            var bands: [Int] = []
            for i in 0..<(bandCount * perBand) {
                levelSeeds.append(SeedDerivation.derive(seed, index: UInt64(i)))
                bands.append(i / perBand)
            }
            let expected: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: levelSeeds, bands: bands)
            let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(spec, seed: seed, bands: bandCount,
                                                                             perBand: perBand)
            #expect(planned.count == bandCount * perBand, "\(seed)")
            #expect(planned == expected, "\(seed)")
            #expect(LevelVarietyPlanner.issues(planned, spec: spec, bands: bands).isEmpty, "\(seed)")
        }
    }

    @Test("planCurriculum is empty for bands or perBand below 1")
    func planCurriculumEmpty() throws {
        let spec: VarietySpec = try Self.spec()
        #expect(LevelVarietyPlanner.planCurriculum(spec, seed: 7, bands: 0, perBand: 20).isEmpty)
        #expect(LevelVarietyPlanner.planCurriculum(spec, seed: 7, bands: 5, perBand: 0).isEmpty)
        #expect(LevelVarietyPlanner.planCurriculum(spec, seed: 7, bands: -1, perBand: 20).isEmpty)
        #expect(LevelVarietyPlanner.planCurriculum(spec, seed: 7, bands: 5, perBand: -1).isEmpty)
        #expect(LevelVarietyPlanner.planCurriculum(spec, seed: 7, bands: 1, perBand: 1).count == 1)
    }

    /// `partialShuffle` equals the front Fisher–Yates pass drawn with `int(i … n − 1)`, leaves the generator
    /// untouched for count ≤ 0 and returns every entry, permuted, when count ≥ n.
    @Test func partialShuffleMatchesTheFrontPass() {
        let values: [Int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
        var counts: [Int] = [-1, 0, 1, 3, 9, 10, 14]
        counts.append(values.count)
        for count in counts {
            var shared: SeededRandom = SeededRandom(seed: 2026)
            var copy: SeededRandom = shared
            let result: [Int] = shared.partialShuffle(values, count: count)
            var expected: [Int] = values
            let taken: Int = max(0, min(count, values.count))
            for index in 0..<taken {
                let other: Int = copy.int(index...(values.count - 1))
                expected.swapAt(index, other)
            }
            #expect(result == Array(expected.prefix(taken)))
            #expect(shared == copy)
            #expect(Set(result).count == result.count)
        }
        var still: SeededRandom = SeededRandom(seed: 5)
        let before: SeededRandom = still
        #expect(still.partialShuffle(values, count: 0).isEmpty)
        #expect(still == before)
        var whole: SeededRandom = SeededRandom(seed: 5)
        #expect(whole.partialShuffle(values, count: 99).sorted() == values)
        var empty: SeededRandom = SeededRandom(seed: 5)
        #expect(empty.partialShuffle([Int](), count: 3).isEmpty)
    }

    /// A variety specification shaped like the earlier games' (five palettes, three ranges).
    private static func spec() throws -> VarietySpec {
        let glow: VarietyRange = try VarietyRange(name: "glow", lower: 0.6, upper: 1.0)
        let hue: VarietyRange = try VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08)
        let scale: VarietyRange = try VarietyRange(name: "spireScale", lower: 0.8, upper: 1.2)
        let palettes: [String] = ["lagoon", "aurora", "ember", "tidal", "dusk"]
        return try VarietySpec(scope: "r03-g05", palettes: palettes, ranges: [glow, hue, scale])
    }

    /// A fresh, empty directory under the temporary directory; the caller removes it.
    private static func makeDirectory() throws -> URL {
        let name: String = "curriculum-helpers-" + UUID().uuidString
        let directory: URL = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
