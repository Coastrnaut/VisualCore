// GeodeLocksmithRecompileTests — feature R03-G25-03 T-R03G2503-031 (agent C) (User Story 2; FR-R03G2503-002,
// FR-R03G2503-010; SC-R03G2503-004; research D7; contracts/compiler.md §Tests).
// Every stored entry of the bundled catalog is compiled again, in the seven ``RecompileRange`` cases of
// ``GeodeLocksmithRecompileTests/ranges``, and compared with the stored entry as canonical bytes:
//   - an authored position p of band index b through `checkAuthored` (recipe index 2 · b + p) and `entry`;
//   - a generated slot s (2 … 19) through `compileSlot`, then moved with `placed` to the stored entry's index. The
//     stored entry of slot s is the one whose `slot` field is s: a band is stored in the order (moves, "gl-key"
//     fingerprint), so a slot is not its place in the band.
// The seen set of each is made of the keys and "gl-key" fingerprints of the band's stored entries with a lower `slot`
// field. The bytes are `GeodeLocksmithCurriculum.encoded()` of a one-entry catalog, so every stored field takes part.
// Each case prints
//   PROBE recompile band <b> part <label> entries <n> equal <n> attempts <a> seconds <t>
// (band an index 0 … 4; attempts = candidates tried, one per authored recipe). Seconds are never asserted. The expected
// entries come from the stored resource (`GeodeLocksmithCurriculumTests.stored`), never from the model.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// One recompile case: a band, some of its authored positions and a range of its generated slots.
struct RecompileRange: Sendable, Equatable, CustomTestStringConvertible {
    /// The band index, 0 … 4.
    let band: Int
    /// The authored positions (a subset of [0, 1]) compiled again, ascending; empty for none.
    let authored: [Int]
    /// The generated slots compiled again, inside 2 … 19 (the entries' `slot` fields).
    let slots: ClosedRange<Int>

    /// "a0+a1+s2…19" or "s11…19".
    var label: String {
        var text: String = ""
        for position in authored { text += "a" + String(position) + "+" }
        return text + "s\(slots.lowerBound)…\(slots.upperBound)"
    }

    var testDescription: String { "band \(band) part \(label)" }
}

/// The byte-for-byte recompile of the stored catalog.
@Suite struct GeodeLocksmithRecompileTests {
    typealias Curriculum = GeodeLocksmithCurriculum
    typealias Manifest = GeodeLocksmithCurriculumManifest
    typealias Compiler = GeodeLocksmithCompiler
    typealias Entry = GeodeLocksmithCurriculumEntry
    typealias Recipe = GeodeLocksmithRecipe

    /// The seven cases (contract §Internal surface): band indices 0 … 2 whole; 3 and 4 each as {a0, a1, 2 … 10} and
    /// {11 … 19}. A case above 10 s serial is split, never merged; ``tableCoversEverySlotOnce()`` checks the table.
    static let ranges: [RecompileRange] = {
        var table: [RecompileRange] = []
        for band in 0..<3 { table.append(RecompileRange(band: band, authored: [0, 1], slots: 2...19)) }
        for band in 3..<5 {
            table.append(RecompileRange(band: band, authored: [0, 1], slots: 2...10))
            table.append(RecompileRange(band: band, authored: [], slots: 11...19))
        }
        return table
    }()

    // MARK: Helpers

    /// The one entry of `entries` with this `authored` flag and `slot` field.
    static func storedEntry(_ entries: [Entry], authored: Bool, slot: Int) throws -> Entry {
        var found: [Entry] = []
        for entry in entries where entry.authored == authored && entry.slot == slot { found.append(entry) }
        try #require(found.count == 1, "\(found.count) stored entries with authored \(authored) slot \(slot)")
        return found[0]
    }

    /// The seen set before slot `slot` was compiled: key and "gl-key" fingerprint of every stored entry of the band
    /// with a lower `slot` field (authored entries hold slots 0 and 1, so they precede every generated slot).
    static func seen(_ entries: [Entry], before slot: Int) -> Set<String> {
        var result: Set<String> = []
        for entry in entries where entry.slot < slot {
            for key in Compiler.seenKeys(of: entry) { result.insert(key) }
        }
        return result
    }

    /// The canonical bytes of `entry`: a one-entry catalog with the standard id and seed.
    static func bytes(_ entry: Entry) -> Data {
        let standard: Manifest = Manifest.standard
        return Curriculum(id: standard.id, seed: standard.seed, entries: [entry], rejections: [:]).encoded()
    }

    /// Authored position `position` of `band` compiled again from its recipe, with the stored entries before it seen.
    static func authoredEntry(band: Int, position: Int, stored: [Entry], varieties: [LevelVariety]) throws -> Entry {
        let standard: Manifest = Manifest.standard
        let index: Int = 2 * band + position
        let recipe: Recipe = standard.authored[index]
        var before: Set<String> = seen(stored, before: position)
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: index, manifest: standard,
                                                                     seen: &before)
        return try Compiler.entry(standard, band: band, index: 20 * band + position, accepted: accepted,
                                  idea: recipe.idea, note: recipe.note, varieties: varieties)
    }

    // MARK: Tests

    /// Each case compiles its entries again, byte for byte equal to the stored ones, and prints `PROBE recompile`.
    @Test(arguments: GeodeLocksmithRecompileTests.ranges)
    func rangeRecompilesByteForByte(range: RecompileRange) throws {
        let standard: Manifest = Manifest.standard
        let stored: [Entry] = try GeodeLocksmithCurriculumTests.storedBand(range.band)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let varieties: [LevelVariety] = Compiler.varieties(standard)
        var fresh: [Entry] = []
        var expected: [Entry] = []
        var attempts: Int = 0
        for position in range.authored {
            fresh.append(try Self.authoredEntry(band: range.band, position: position, stored: stored,
                                                varieties: varieties))
            expected.append(try Self.storedEntry(stored, authored: true, slot: position))
            attempts += 1
        }
        for slot in range.slots {
            let old: Entry = try Self.storedEntry(stored, authored: false, slot: slot)
            let made: Entry = try Compiler.compileSlot(standard, band: range.band, slot: slot,
                                                       seen: Self.seen(stored, before: slot))
            fresh.append(try Compiler.placed(made, manifest: standard, index: old.index))
            expected.append(old)
            attempts += old.attempt + 1
        }
        let elapsed: String = GeodeLocksmithCurriculumTests.seconds(clock.now - started)
        try #require(fresh.count == range.authored.count + range.slots.count && fresh.count == expected.count)
        var equal: Int = 0
        for position in 0..<fresh.count {
            let old: Entry = expected[position]
            let same: Bool = Self.bytes(fresh[position]) == Self.bytes(old)
            #expect(same, "\(old.level.id) (slot \(old.slot), attempt \(old.attempt)) differs from its recompile")
            if same { equal += 1 }
        }
        print("PROBE recompile band \(range.band) part \(range.label) entries \(fresh.count) equal \(equal) "
              + "attempts \(attempts) seconds \(elapsed)")
    }

    /// The table holds seven cases and covers the authored positions 0 and 1 and the generated slots 2 … 19 of every
    /// band exactly once.
    @Test func tableCoversEverySlotOnce() {
        #expect(Self.ranges.count == 7)
        var covered: [Int] = [Int](repeating: 0, count: 100)
        for range in Self.ranges {
            let inside: Bool = (0...4).contains(range.band) && range.slots.lowerBound >= 2
                && range.slots.upperBound <= 19
            #expect(inside, "\(range.testDescription)")
            if !inside { continue }
            for position in range.authored {
                #expect(position == 0 || position == 1, "\(range.testDescription)")
                if position == 0 || position == 1 { covered[20 * range.band + position] += 1 }
            }
            for slot in range.slots { covered[20 * range.band + slot] += 1 }
        }
        for index in 0..<covered.count {
            #expect(covered[index] == 1, "band \(index / 20) slot \(index % 20) covered \(covered[index]) times")
        }
    }

    /// The public whole-band compile of the first band returns the stored entries 0 … 19 byte for byte, in the stored
    /// order; a band outside the manifest is refused (T-R03G2503-072).
    @Test func compileBandReturnsTheStoredBand() throws {
        let standard: Manifest = Manifest.standard
        let stored: [Entry] = try GeodeLocksmithCurriculumTests.storedBand(0)
        let made: [Entry] = try Compiler.compileBand(standard, band: 0)
        try #require(made.count == 20 && stored.count == 20)
        for position in 0..<20 {
            #expect(Self.bytes(made[position]) == Self.bytes(stored[position]), "position \(position)")
        }
        for band in [-1, 5] {
            #expect(throws: GeodeLocksmithCurriculumError.shape(band: band, reason: "band"), "band \(band)") {
                _ = try Compiler.compileBand(standard, band: band)
            }
        }
    }
}
