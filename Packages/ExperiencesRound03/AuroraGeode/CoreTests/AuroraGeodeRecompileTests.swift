// AuroraGeodeRecompileTests — feature R03-G23-03 T-R03G2303-019 (agent C) (User Story 2; FR-R03G2303-002, 007, 011;
// SC-R03G2303-004, 007; research D7; contracts/compiler.md §Tests; tasks.md §Range tables). Every stored entry is
// compiled again and compared byte for byte, in the 8 ``RecompileRange`` cases, on the host and on iOS 27.2 alike:
//   - the two authored slots of a band through `authoredSlots`, which returns them at their stored indices;
//   - a generated slot 2 … 19 through `compileSlot`, with the band's stored authored entries and its stored generated
//     entries of lower `slot` as the seen set (`seenKeys(of:)`) and the goal counts (`goalKey`), then moved to the
//     stored index with `placed`. The stored entry is found by band and `slot`, never by index: generated entries are
//     stored by moves and fingerprint.
// The compared bytes are the canonical bytes of the whole entry: `encoded()` of a one-entry catalog with the stored id
// and seed. Each case asserts its number of solver runs (25, 21, 24, 20, 7, 5, 5, 3: 110 in all) and, through the
// observer, that the counter's placements · f! equal the solver's solution count on every one of them. No sum over the
// cases is taken, since parallel cases share no state. Seconds are printed (`PROBE recompile`), never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// One recompile case: a band index, whether its two authored slots are included, and a range of filler slots.
struct RecompileRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// Whether the authored slots 0 and 1 are recompiled too.
    let authored: Bool
    /// The generated slots, inside 2 … 19 (filler positions, not places in band order).
    let slots: ClosedRange<Int>
    /// The model's number of solver runs of the case (accepted slots plus refused solves).
    let solves: Int

    /// The case's name in the printed lines and the test log: "band=<b> slots=[authored+]<x>…<y>".
    var testDescription: String {
        "band=\(band) slots=\(authored ? "authored+" : "")\(slots.lowerBound)…\(slots.upperBound)"
    }
}

@Suite struct AuroraGeodeRecompileTests {
    typealias Curriculum = AuroraGeodeCurriculum
    typealias Entry = AuroraGeodeCurriculumEntry
    typealias Compiler = AuroraGeodeCompiler
    typealias Record = AuroraGeodeCompiler.SolveRecord

    // MARK: The range table (tasks.md §Range tables)

    /// The recompile cases. A case over 10 s serial is split further by slots, never merged.
    static let ranges: [RecompileRange] = {
        var table: [RecompileRange] = []
        table.append(RecompileRange(band: 0, authored: true, slots: 2...19, solves: 25))
        table.append(RecompileRange(band: 1, authored: true, slots: 2...19, solves: 21))
        table.append(RecompileRange(band: 2, authored: true, slots: 2...19, solves: 24))
        table.append(RecompileRange(band: 3, authored: true, slots: 2...19, solves: 20))
        table.append(RecompileRange(band: 4, authored: true, slots: 2...6, solves: 7))
        table.append(RecompileRange(band: 4, authored: false, slots: 7...11, solves: 5))
        table.append(RecompileRange(band: 4, authored: false, slots: 12...16, solves: 5))
        table.append(RecompileRange(band: 4, authored: false, slots: 17...19, solves: 3))
        return table
    }()

    // MARK: Helpers

    /// The canonical bytes of the whole `entry`: a one-entry catalog with the stored id and seed.
    static func bytes(_ entry: Entry, of catalog: Curriculum) -> Data {
        Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:]).encoded()
    }

    /// The one stored entry of `band` whose `slot` is `slot`.
    static func storedEntry(_ catalog: Curriculum, band: Int, slot: Int) throws -> Entry {
        var found: [Entry] = []
        for entry in catalog.entries where entry.band == band && entry.slot == slot { found.append(entry) }
        try #require(found.count == 1, "\(found.count) stored entries at band index \(band) slot \(slot)")
        return found[0]
    }

    /// The seen set and goal counts before `slot` of `band` is filled: the band's stored entries of lower `slot`, the
    /// authored slots 0 and 1 among them.
    static func inputs(_ catalog: Curriculum, band: Int, slot: Int) -> (seen: Set<String>, goals: [String: Int]) {
        var seen: Set<String> = []
        var goals: [String: Int] = [:]
        for entry in catalog.entries where entry.band == band && entry.slot < slot {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
            goals[Compiler.goalKey(entry.level), default: 0] += 1
        }
        return (seen: seen, goals: goals)
    }

    /// Compares the bytes of a recompiled entry with the stored one; names the slot and both lines on a difference.
    static func compare(_ fresh: Entry, _ stored: Entry, of catalog: Curriculum) {
        let equal: Bool = bytes(fresh, of: catalog) == bytes(stored, of: catalog)
        #expect(equal, """
            \(stored.level.id) band index \(stored.band) slot \(stored.slot): attempt \(fresh.attempt) \
            target \(fresh.target.line), stored attempt \(stored.attempt) target \(stored.target.line)
            """)
        #expect(fresh == stored, "\(stored.level.id) entry")
    }

    // MARK: Tests

    /// The range table covers every slot of every band exactly once.
    @Test func rangesCoverEverySlotOnce() {
        var covered: [Int] = []
        var solves: Int = 0
        for range in Self.ranges {
            #expect(range.band >= 0 && range.band < 5, "\(range.testDescription)")
            #expect(range.slots.lowerBound >= 2 && range.slots.upperBound < 20, "\(range.testDescription)")
            if range.authored {
                covered.append(20 * range.band)
                covered.append(20 * range.band + 1)
            }
            for slot in range.slots { covered.append(20 * range.band + slot) }
            solves += range.solves
        }
        #expect(Self.ranges.count == 8)
        #expect(covered.sorted() == Array(0..<100))
        #expect(solves == 110)
    }

    @Test(arguments: AuroraGeodeRecompileTests.ranges)
    func recompileMatchesTheResource(range: RecompileRange) throws {
        let catalog: Curriculum = try AuroraGeodeCurriculumTests.stored.get()
        let manifest: AuroraGeodeCurriculumManifest = AuroraGeodeCurriculumManifest.standard
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var records: [Record] = []
        let observe: (AuroraGeodeCompiler.Event) -> Void = { (event: AuroraGeodeCompiler.Event) -> Void in
            if case .solved(let record) = event { records.append(record) }
        }
        var compared: Int = 0
        if range.authored {
            let fresh: [Entry] = try Compiler.authoredSlots(manifest, band: range.band, observe: observe)
            try #require(fresh.count == 2, "\(fresh.count) authored entries")
            for slot in 0..<2 {
                Self.compare(fresh[slot], try Self.storedEntry(catalog, band: range.band, slot: slot), of: catalog)
                compared += 1
            }
        }
        for slot in range.slots {
            let stored: Entry = try Self.storedEntry(catalog, band: range.band, slot: slot)
            let before: (seen: Set<String>, goals: [String: Int]) = Self.inputs(catalog, band: range.band, slot: slot)
            let compiled: Entry = try Compiler.compileSlot(manifest, band: range.band, slot: slot, seen: before.seen,
                                                           goals: before.goals, observe: observe)
            #expect(compiled.index == 20 * range.band + slot, "slot \(slot) compiled at index \(compiled.index)")
            let fresh: Entry = try Compiler.placed(compiled, manifest: manifest, index: stored.index)
            Self.compare(fresh, stored, of: catalog)
            compared += 1
        }
        #expect(compared == range.slots.count + (range.authored ? 2 : 0))
        #expect(records.count == range.solves, "\(records.count) solver runs, model \(range.solves)")
        for record in records {
            #expect(record.band == range.band)
            #expect(record.freeSources == 1 || record.freeSources == 2, "\(record.freeSources) free sources")
            let orders: Int = record.freeSources == 2 ? 2 : 1
            #expect(record.solutionCount == record.placements * orders,
                    "counter \(record.placements) solver \(String(describing: record.solutionCount))")
            #expect(record.agrees)
        }
        print("PROBE recompile \(range.testDescription) seconds=\(AuroraGeodeOracleTests.seconds(clock.now - started))")
    }
}
