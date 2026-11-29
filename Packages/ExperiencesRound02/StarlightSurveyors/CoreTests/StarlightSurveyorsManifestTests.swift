// StarlightSurveyorsManifestTests — feature 542 (R02-G25-02) T-R02G2502-002 (FR-R02G2502-001, 006, 009; clarification
// Q1). Host checks of the 100-entry manifest copied from the archived design (`python3 scripts/planning_index.py levels
// --experience R02-G25`): numbers 1 … 100, 20 entries per band, budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by
// band and inside the kernel's budget range, distinct planned seeds whose XOR and wrapping sum equal the archived
// table's, emphasis, concept and keep-out repeating with period 5 in manifest order (4 of each per band), the witness
// paths, the provenance, the error codes the content pipeline adds, and a few entries pinned literally to the archived
// table. Explicit types and plain loops keep the type checker fast on CI. Modelled on `CrystalQuarryManifestTests`
// (feature 532).
import XCTest
@testable import StarlightSurveyorsCore

final class StarlightSurveyorsManifestTests: XCTestCase {
    /// The budget range of each band, 1 … 5.
    static let bandBudgets: [ClosedRange<Int>] = [8...11, 10...13, 12...15, 14...17, 16...19]

    /// The five control emphases, in the archived cycle order (level n carries (n − 1) mod 5).
    static let emphases: [String] = ["inspect parallax", "commit alignment", "rotate observatory", "align aperture",
                                     "move sightline"]

    /// The five required concepts, in the archived cycle order.
    static let concepts: [String] = ["pinhole projection residual", "three-axis rotation bounds",
                                     "aperture intersection", "near-plane positive depth", "target ray uniqueness"]

    /// The five keep-out phrases, in the archived cycle order.
    static let keepOuts: [String] = ["bright rays obscure aperture", "gimbal lock from Euler controls",
                                     "negative depth projection", "unreachable target ray", "viewpoint affects win"]

    /// The manifest has 100 entries numbered 1 … 100, 20 per band in band order, budgets in the band's range and the
    /// kernel's range, and 100 distinct planned seeds.
    func testManifestShape() {
        let entries: [StarlightSurveyorsManifestEntry] = StarlightSurveyorsManifest.entries
        XCTAssertEqual(entries.count, 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for offset in 0..<entries.count {
            let entry: StarlightSurveyorsManifestEntry = entries[offset]
            XCTAssertEqual(entry.number, offset + 1)
            XCTAssertEqual(entry.band, offset / 20 + 1, "entry \(entry.number) band")
            if (1...5).contains(entry.band) {
                perBand[entry.band - 1] += 1
                XCTAssertTrue(Self.bandBudgets[entry.band - 1].contains(entry.budget), "entry \(entry.number) budget")
            }
            XCTAssertTrue(StarlightSurveyorsLevel.budgets.contains(entry.budget), "entry \(entry.number) kernel")
            XCTAssertTrue(StarlightSurveyorsLevel.difficulties.contains(entry.band), "entry \(entry.number) band")
            seeds.insert(entry.plannedSeed)
        }
        XCTAssertEqual(perBand, [20, 20, 20, 20, 20])
        XCTAssertEqual(seeds.count, 100)
    }

    /// The seeds of all 100 entries equal the archived table's: their XOR and their sum modulo 2⁶⁴, computed from the
    /// output of `planning_index.py levels --experience R02-G25`.
    func testManifestSeedChecksums() {
        var xor: UInt64 = 0
        var sum: UInt64 = 0
        for entry in StarlightSurveyorsManifest.entries {
            xor ^= entry.plannedSeed
            sum = sum &+ entry.plannedSeed
        }
        XCTAssertEqual(xor, 0xdc66_fd0e_3f79_096e)
        XCTAssertEqual(sum, 0x1df1_1ee6_38d3_1d7a)
    }

    /// Emphasis, concept and keep-out repeat with period 5 in manifest order: 20 entries of each overall and 4 of each
    /// per band.
    func testManifestCycles() {
        var emphasisCounts: [String: Int] = [:]
        var conceptCounts: [String: Int] = [:]
        var keepOutCounts: [String: Int] = [:]
        var perBand: [String: Int] = [:]
        for entry in StarlightSurveyorsManifest.entries {
            let cycle: Int = (entry.number - 1) % 5
            XCTAssertEqual(entry.emphasis, Self.emphases[cycle], "entry \(entry.number) emphasis")
            XCTAssertEqual(entry.concept, Self.concepts[cycle], "entry \(entry.number) concept")
            XCTAssertEqual(entry.keepOut, Self.keepOuts[cycle], "entry \(entry.number) keep-out")
            emphasisCounts[entry.emphasis, default: 0] += 1
            conceptCounts[entry.concept, default: 0] += 1
            keepOutCounts[entry.keepOut, default: 0] += 1
            perBand["\(entry.band) \(entry.emphasis)", default: 0] += 1
        }
        XCTAssertEqual(emphasisCounts.count, 5)
        XCTAssertEqual(conceptCounts.count, 5)
        XCTAssertEqual(keepOutCounts.count, 5)
        for index in 0..<5 {
            XCTAssertEqual(emphasisCounts[Self.emphases[index]], 20, Self.emphases[index])
            XCTAssertEqual(conceptCounts[Self.concepts[index]], 20, Self.concepts[index])
            XCTAssertEqual(keepOutCounts[Self.keepOuts[index]], 20, Self.keepOuts[index])
        }
        for band in 1...5 {
            for emphasis in Self.emphases {
                XCTAssertEqual(perBand["\(band) \(emphasis)"], 4, "band \(band) \(emphasis)")
            }
        }
    }

    /// The budgets run through each band's range in the archived pattern: the budget of the k-th entry of a band
    /// (k = 0 … 19) is the band's lowest budget + (k + 1) mod 4.
    func testManifestBudgetPattern() {
        for entry in StarlightSurveyorsManifest.entries {
            guard (1...5).contains(entry.band) else {
                XCTFail("entry \(entry.number) band \(entry.band)")
                continue
            }
            let position: Int = (entry.number - 1) % 20
            let expected: Int = Self.bandBudgets[entry.band - 1].lowerBound + (position + 1) % 4
            XCTAssertEqual(entry.budget, expected, "entry \(entry.number) budget")
        }
    }

    /// A few entries equal the archived table literally: seed, band, budget, emphasis, concept and keep-out.
    func testPinnedEntries() {
        let pinned: [StarlightSurveyorsManifestEntry] = [
            StarlightSurveyorsManifestEntry(number: 1, plannedSeed: 0xf20c_313f_44ff_4e65, band: 1, budget: 9,
                                            emphasis: "inspect parallax", concept: "pinhole projection residual",
                                            keepOut: "bright rays obscure aperture"),
            StarlightSurveyorsManifestEntry(number: 20, plannedSeed: 0x7826_8b9a_1cd7_04c6, band: 1, budget: 8,
                                            emphasis: "move sightline", concept: "target ray uniqueness",
                                            keepOut: "viewpoint affects win"),
            StarlightSurveyorsManifestEntry(number: 21, plannedSeed: 0x2da5_3240_49f3_b248, band: 2, budget: 11,
                                            emphasis: "inspect parallax", concept: "pinhole projection residual",
                                            keepOut: "bright rays obscure aperture"),
            StarlightSurveyorsManifestEntry(number: 50, plannedSeed: 0x6dd7_70f5_b1a7_d246, band: 3, budget: 14,
                                            emphasis: "move sightline", concept: "target ray uniqueness",
                                            keepOut: "viewpoint affects win"),
            StarlightSurveyorsManifestEntry(number: 64, plannedSeed: 0x4cd5_62e8_49ea_46c1, band: 4, budget: 14,
                                            emphasis: "align aperture", concept: "near-plane positive depth",
                                            keepOut: "unreachable target ray"),
            StarlightSurveyorsManifestEntry(number: 83, plannedSeed: 0x1791_314c_d324_8b7d, band: 5, budget: 19,
                                            emphasis: "rotate observatory", concept: "aperture intersection",
                                            keepOut: "negative depth projection"),
            StarlightSurveyorsManifestEntry(number: 100, plannedSeed: 0x446f_73a9_c9a3_201f, band: 5, budget: 16,
                                            emphasis: "move sightline", concept: "target ray uniqueness",
                                            keepOut: "viewpoint affects win"),
        ]
        let entries: [StarlightSurveyorsManifestEntry] = StarlightSurveyorsManifest.entries
        for expected in pinned {
            XCTAssertEqual(entries[expected.number - 1], expected, "entry \(expected.number)")
        }
    }

    /// Each entry's witness path is the manifest's required artifact, numbered with three digits.
    func testWitnessPaths() {
        let entries: [StarlightSurveyorsManifestEntry] = StarlightSurveyorsManifest.entries
        XCTAssertEqual(entries[0].witnessPath, "docs/games/starlight-surveyors/levels/001.witness.json")
        XCTAssertEqual(entries[41].witnessPath, "docs/games/starlight-surveyors/levels/042.witness.json")
        XCTAssertEqual(entries[99].witnessPath, "docs/games/starlight-surveyors/levels/100.witness.json")
        var paths: Set<String> = []
        for entry in entries { paths.insert(entry.witnessPath) }
        XCTAssertEqual(paths.count, 100)
    }

    /// The provenance names the archived source, its section and the command that prints it.
    func testProvenance() {
        let text: String = StarlightSurveyorsManifest.provenance
        XCTAssertTrue(text.contains("docs/archive/planning/rounds/round2.md"))
        XCTAssertTrue(text.contains("6.25.18"))
        XCTAssertTrue(text.contains("planning_index.py levels --experience R02-G25"))
    }

    /// The refusals the content pipeline adds keep their stable reason codes; the kernel's codes are unchanged.
    func testContentErrorCodes() {
        let generation: StarlightSurveyorsError = .generation(42)
        let witness: StarlightSurveyorsError = .witness("digests")
        XCTAssertEqual(generation.reasonCode, "r02-g25.generation")
        XCTAssertEqual(witness.reasonCode, "r02-g25.witness")
        XCTAssertNotEqual(generation, .generation(43))
        XCTAssertNotEqual(witness, .witness("report"))
        XCTAssertEqual(StarlightSurveyorsError.malformed("x").reasonCode, "r02-g25.malformed")
        XCTAssertEqual(StarlightSurveyorsError.newerSchema(2).reasonCode, "r02-g25.newer-schema")
    }

    /// Entries round-trip through their Codable form unchanged.
    func testEntryCodable() throws {
        let entry: StarlightSurveyorsManifestEntry = StarlightSurveyorsManifest.entries[63]
        let data: Data = try JSONEncoder().encode(entry)
        let decoded: StarlightSurveyorsManifestEntry = try JSONDecoder().decode(StarlightSurveyorsManifestEntry.self,
                                                                                from: data)
        XCTAssertEqual(decoded, entry)
    }
}
