// CrystalQuarryManifestTests — feature 532 (R02-G24-02) T-R02G2402-002 (FR-R02G2402-001; clarification Q1). Host
// checks of the 100-entry manifest copied from the archived design (`python3 scripts/planning_index.py levels
// --experience R02-G24`): numbers 1 … 100, 20 entries per band, budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by
// band and inside the kernel's budget range, distinct planned seeds, five control emphases and five required concepts
// of 20 entries each, the emphasis and concept cycles, the provenance, the error codes the content pipeline adds, and a
// few entries pinned literally to the archived table. Explicit types and plain loops keep the type checker fast on CI.
// Modelled on the manifest part of `ErosionPainterGeneratorTests` (feature 522).
import Testing
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryManifestTests {
    /// The budget range of each band, 1 … 5.
    static let bandBudgets: [ClosedRange<Int>] = [8...11, 10...13, 12...15, 14...17, 16...19]

    /// The five control emphases, in the archived cycle order.
    static let emphases: [String] = ["expose gem", "commit path", "select fracture seam", "rotate cleavage",
                                     "split chunk"]

    /// The five required concepts, in the archived cycle order.
    static let concepts: [String] = ["Voronoi chunk adjacency", "valid cut-set", "gem survival",
                                     "exposed seam connectivity", "fracture action budget"]

    /// The manifest has 100 entries numbered 1 … 100, 20 per band in band order, budgets in the band's range and the
    /// kernel's range, and 100 distinct planned seeds.
    @Test func manifestShape() {
        let entries: [CrystalQuarryManifestEntry] = CrystalQuarryManifest.entries
        #expect(entries.count == 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for (offset, entry) in entries.enumerated() {
            #expect(entry.number == offset + 1)
            let expectedBand: Int = offset / 20 + 1
            #expect(entry.band == expectedBand, "entry \(entry.number) band")
            if (1...5).contains(entry.band) {
                perBand[entry.band - 1] += 1
                #expect(Self.bandBudgets[entry.band - 1].contains(entry.budget), "entry \(entry.number) budget")
            }
            #expect(CrystalQuarryLevel.budgets.contains(entry.budget), "entry \(entry.number) outside the kernel")
            #expect(CrystalQuarryLevel.difficulties.contains(entry.band), "entry \(entry.number) difficulty")
            seeds.insert(entry.plannedSeed)
        }
        #expect(perBand == [20, 20, 20, 20, 20])
        #expect(seeds.count == 100)
    }

    /// Five emphases and five concepts, 20 entries each; entry n carries emphasis and concept (n − 1) mod 5, as in
    /// the archived table.
    @Test func manifestEmphasesAndConcepts() {
        var emphasisCounts: [String: Int] = [:]
        var conceptCounts: [String: Int] = [:]
        for entry in CrystalQuarryManifest.entries {
            emphasisCounts[entry.emphasis, default: 0] += 1
            conceptCounts[entry.concept, default: 0] += 1
            let cycle: Int = (entry.number - 1) % 5
            #expect(entry.emphasis == Self.emphases[cycle], "entry \(entry.number) emphasis")
            #expect(entry.concept == Self.concepts[cycle], "entry \(entry.number) concept")
        }
        #expect(emphasisCounts.count == 5)
        #expect(conceptCounts.count == 5)
        for emphasis in Self.emphases { #expect(emphasisCounts[emphasis] == 20, "\(emphasis)") }
        for concept in Self.concepts { #expect(conceptCounts[concept] == 20, "\(concept)") }
    }

    /// The budgets run through each band's range in the archived pattern: within a band, the budget of the k-th
    /// entry (k = 0 … 19) is the band's lowest budget + (k + 1) mod 4.
    @Test func manifestBudgetPattern() {
        for entry in CrystalQuarryManifest.entries {
            let band: Int = entry.band
            guard (1...5).contains(band) else {
                Issue.record("entry \(entry.number) band \(band)")
                continue
            }
            let position: Int = (entry.number - 1) % 20
            let expected: Int = Self.bandBudgets[band - 1].lowerBound + (position + 1) % 4
            #expect(entry.budget == expected, "entry \(entry.number) budget")
        }
    }

    /// A few entries equal the archived table literally: seed, band, budget, emphasis and concept.
    @Test func pinnedEntries() {
        let pinned: [CrystalQuarryManifestEntry] = [
            CrystalQuarryManifestEntry(number: 1, plannedSeed: 0xc1aa_c3e8_4cdb_abba, band: 1, budget: 9,
                                       emphasis: "expose gem", concept: "Voronoi chunk adjacency"),
            CrystalQuarryManifestEntry(number: 20, plannedSeed: 0xa025_41ac_c5fe_6593, band: 1, budget: 8,
                                       emphasis: "split chunk", concept: "fracture action budget"),
            CrystalQuarryManifestEntry(number: 21, plannedSeed: 0x821e_7423_ce0d_5442, band: 2, budget: 11,
                                       emphasis: "expose gem", concept: "Voronoi chunk adjacency"),
            CrystalQuarryManifestEntry(number: 50, plannedSeed: 0x8de2_c756_d226_5384, band: 3, budget: 14,
                                       emphasis: "split chunk", concept: "fracture action budget"),
            CrystalQuarryManifestEntry(number: 64, plannedSeed: 0x75b7_eb61_1438_0729, band: 4, budget: 14,
                                       emphasis: "rotate cleavage", concept: "exposed seam connectivity"),
            CrystalQuarryManifestEntry(number: 83, plannedSeed: 0x1665_5e7f_43a4_19b4, band: 5, budget: 19,
                                       emphasis: "select fracture seam", concept: "gem survival"),
            CrystalQuarryManifestEntry(number: 100, plannedSeed: 0x9333_f0c5_a757_6dbd, band: 5, budget: 16,
                                       emphasis: "split chunk", concept: "fracture action budget"),
        ]
        let entries: [CrystalQuarryManifestEntry] = CrystalQuarryManifest.entries
        for expected in pinned {
            #expect(entries[expected.number - 1] == expected, "entry \(expected.number)")
        }
    }

    /// The provenance names the archived source and the command that prints it.
    @Test func provenance() {
        let text: String = CrystalQuarryManifest.provenance
        #expect(text.contains("docs/archive/planning/rounds/round2.md"))
        #expect(text.contains("planning_index.py levels --experience R02-G24"))
    }

    /// The refusals the content pipeline adds keep their stable reason codes.
    @Test func contentErrorCodes() {
        let generation: CrystalQuarryError = .generation(42)
        let witness: CrystalQuarryError = .witness("digest")
        #expect(generation.reasonCode == "r02-g24.generation")
        #expect(witness.reasonCode == "r02-g24.witness")
        #expect(generation != .generation(43))
    }
}
