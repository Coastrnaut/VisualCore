// MoireObservatoryRecompileTests — feature R03-G22-03 T-R03G2203-023 (agent H) (User Story 2; FR-R03G2203-002,
// FR-R03G2203-010; SC-R03G2203-004; research D7; contracts/compiler.md §Tests). Every stored entry is compiled again
// from the standard manifest and compared byte for byte with the resource, one `RecompileRange` per case. A slot is a
// filler slot, not a position in the band: slots 0 and 1 are the band's recipes and slots 2 … 19 the generated levels,
// which the band stores sorted by moves. A stored entry is therefore found by its `slot` field.
// - A recipe goes through `checkAuthored` with the stored recipes before it as the seen set; its entry is built here
//   from the accepted level, the recipe and the variety plan.
// - A generated slot goes through `compileSlot` with the band's recipes and the stored levels of lower slots as the
//   seen set, then through `placed` to its stored index.
// Each case prints `PROBE recompile …`; its seconds are never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// A band and a range of its filler slots 0 … 19 that one case recompiles.
struct RecompileRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The filler slots, inside 0 … 19; 0 and 1 are the recipes.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

@Suite struct MoireObservatoryRecompileTests {
    typealias Curriculum = MoireObservatoryCurriculum
    typealias Manifest = MoireObservatoryCurriculumManifest
    typealias Compiler = MoireObservatoryCompiler
    typealias Entry = MoireObservatoryCurriculumEntry
    typealias Level = MoireObservatoryLevel

    /// The recompile cases, fixed by `recompile-measure`: a case over 10 s serial is split further, never merged.
    static let ranges: [RecompileRange] = [
        // BEGIN RECOMPILE TABLE
        RecompileRange(band: 0, slots: 0...19),
        RecompileRange(band: 1, slots: 0...19),
        RecompileRange(band: 2, slots: 0...19),
        RecompileRange(band: 3, slots: 0...19),
        RecompileRange(band: 4, slots: 0...19),
        // END RECOMPILE TABLE
    ]

    /// The keys of the band's stored entries that were accepted before filler slot `slot`.
    static func seen(_ band: [Entry], before slot: Int) -> Set<String> {
        var keys: Set<String> = []
        for entry in band where entry.slot < slot {
            for key in Compiler.seenKeys(of: entry) { keys.insert(key) }
        }
        return keys
    }

    /// The variety plan of FR-R03G2203-011 for the standard seed.
    static func plan() throws -> [LevelVariety] {
        let ranges: [VarietyRange] = [
            try VarietyRange(name: "fringeGlow", lower: 0.8, upper: 1.2),
            try VarietyRange(name: "shimmer", lower: 0.85, upper: 1.15),
            try VarietyRange(name: "driftPace", lower: 0.9, upper: 1.1),
        ]
        let spec: VarietySpec = try VarietySpec(
            scope: "r03-g22", palettes: ["dusk", "aurora", "nebula", "ember", "deepfield"], ranges: ranges)
        return LevelVarietyPlanner.planCurriculum(spec, seed: Manifest.standard.seed, bands: 5, perBand: 20)
    }

    /// Recipe `slot` of `band` compiled again, as the entry at catalog position 20 · band + slot.
    static func recipeEntry(_ band: Int, _ slot: Int, seen: Set<String>) throws -> Entry {
        let recipe: MoireObservatoryRecipe = Manifest.standard.authored[2 * band + slot]
        var keys: Set<String> = seen
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: 2 * band + slot,
                                                                     manifest: Manifest.standard, seen: &keys)
        let index: Int = 20 * band + slot
        let witness: MoireWitness = accepted.witness
        let level: Level = try #require(Compiler.rebuilt(accepted.level, id: CheckOrder.id(index),
                                                         budget: witness.moveCount + accepted.slack))
        let contrast: MoireContrast = try #require(witness.contrast)
        let variety: LevelVariety = try plan()[index]
        return Entry(index: index, band: band, world: index / 10 + 1, tier: index / 10 + 1, slot: recipe.position,
                     attempt: recipe.search, authored: true, level: level, target: witness.target,
                     moves: witness.moves, moveCount: witness.moveCount, solutionCount: witness.solutionCount,
                     work: witness.work, repairs: accepted.repairs, contrast: contrast, idea: recipe.idea,
                     note: recipe.note, palette: variety.paletteID, variety: variety.values)
    }

    @Test(arguments: MoireObservatoryRecompileTests.ranges)
    func rangeRecompilesByteForByte(range: RecompileRange) throws {
        let all: [Entry] = try MoireObservatoryCurriculumTests.catalog().entries
        let band: [Entry] = Array(all[(20 * range.band)..<(20 * range.band + 20)])
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var attempts: Int = 0
        var recipes: [String] = []
        var equal: Int = 0
        for slot in range.slots {
            let matches: [Entry] = band.filter { (entry: Entry) -> Bool in entry.slot == slot }
            try #require(matches.count == 1, "\(matches.count) stored entries of slot \(slot)")
            let stored: Entry = matches[0]
            let keys: Set<String> = Self.seen(band, before: slot)
            let fresh: Entry
            if slot < 2 {
                fresh = try Self.recipeEntry(range.band, slot, seen: keys)
                recipes.append(String(slot))
                attempts += 1
            } else {
                let compiled: Entry = try Compiler.compileSlot(Manifest.standard, band: range.band, slot: slot,
                                                               seen: keys)
                fresh = try Compiler.placed(compiled, manifest: Manifest.standard, index: stored.index)
                attempts += compiled.attempt + 1
            }
            let same: Bool = MoireObservatoryCurriculumTests.bytes([fresh])
                == MoireObservatoryCurriculumTests.bytes([stored])
            #expect(same, "\(stored.level.id) (slot \(slot)) differs from its recompile")
            if same { equal += 1 }
        }
        #expect(equal == range.slots.count)
        let elapsed: String = MoireObservatoryCurriculumTests.seconds(clock.now - started)
        let authored: String = recipes.isEmpty ? "-" : recipes.joined(separator: ",")
        print("PROBE recompile \(range.testDescription) authored \(authored) attempts \(attempts) seconds \(elapsed)")
    }

    /// The table covers every slot of every band exactly once.
    @Test func rangesCoverEverySlotOnce() throws {
        var times: [Int] = Array(repeating: 0, count: 100)
        for range in Self.ranges {
            try #require(range.band >= 0 && range.band < 5 && range.slots.upperBound < 20)
            for slot in range.slots { times[20 * range.band + slot] += 1 }
        }
        #expect(times == Array(repeating: 1, count: 100))
    }
}
