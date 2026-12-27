// SnowflakeFoundryRecompileTests — feature R03-G24-03 T-R03G2403-031 (agent I; the range table is the lead's) (User
// Story 2; FR-R03G2403-002, FR-R03G2403-010; SC-R03G2403-004; research D8; contracts/compiler.md §Tests).
// Every stored entry of the bundled catalog is compiled again, in the nine ``RecompileRange`` cases of
// ``SnowflakeFoundryRecompileTests/ranges``, and compared with the stored entry as canonical bytes:
//   - an authored position p of band b through `authoredEntry` (recipe index 2 · b + p) with the band's stored authored
//     entries of lower position as the seen set;
//   - a generated slot s (2 … 19) through `compileSlot` with the band's stored authored entries and its stored
//     generated entries of lower `slot` as the seen set, then moved with `placed` to the stored entry's index. The
//     stored entry of slot s is the one whose `slot` field is s: a band is stored in the order (moves, "sf-key"
//     fingerprint), so a slot is never its position in the band.
// The bytes are `SnowflakeFoundryCurriculum.encoded()` of a one-entry catalog, so every stored field takes part. Each
// case prints
//   PROBE recompile band <b> part <label> slots <x>…<y> authored <i,…|-> attempts <a> growths <g> seconds <t>
// (band an index 0 … 4; attempts = candidates tried, one per authored recipe; growths = one per draft and one per rule
// counted, from the drafts drawn again after the clock stopped). Seconds are printed, never asserted. The expected
// entries come from the stored resource (`SnowflakeFoundryCurriculumTests.stored`), never from the model; the model's
// growths of a whole band are printed beside the measured ones.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

/// One recompile case: a band, some of its authored positions and a range of its generated slots.
struct RecompileRange: Sendable, CustomTestStringConvertible {
    /// The band index, 0 … 4.
    let band: Int
    /// The authored positions (0, 1) compiled again, ascending; empty for none.
    let authored: [Int]
    /// The generated slots compiled again, inside 2 … 19 (the entries' `slot` fields).
    let slots: ClosedRange<Int>

    /// Whether the case holds all 20 entries of its band.
    var isWholeBand: Bool { authored == [0, 1] && slots == 2...19 }

    /// "whole", else "a0+a1-s2…7" or "s8…11".
    var label: String {
        if isWholeBand { return "whole" }
        var text: String = ""
        for position in authored { text += (text.isEmpty ? "a" : "+a") + String(position) }
        if !text.isEmpty { text += "-" }
        return text + "s\(slots.lowerBound)…\(slots.upperBound)"
    }

    var testDescription: String { "band \(band) part \(label)" }
}

/// The byte-for-byte recompile of the stored catalog.
@Suite struct SnowflakeFoundryRecompileTests {
    typealias Curriculum = SnowflakeFoundryCurriculum
    typealias Manifest = SnowflakeFoundryCurriculumManifest
    typealias Compiler = SnowflakeFoundryCompiler
    typealias Entry = SnowflakeFoundryCurriculumEntry

    // MARK: The recompile table (lead)

    /// The nine cases (contract §Tests): band indices 0 … 3 whole; 4 as {a0, a1, 2 … 7}, {8 … 11}, {12 … 14},
    /// {15 … 17}, {18 … 19}. A case above 10 s serial is split, never merged; ``tableCoversEverySlotOnce()`` checks it.
    static let ranges: [RecompileRange] = {
        var table: [RecompileRange] = []
        // BEGIN RECOMPILE TABLE
        table.append(RecompileRange(band: 0, authored: [0, 1], slots: 2...19))
        table.append(RecompileRange(band: 1, authored: [0, 1], slots: 2...19))
        table.append(RecompileRange(band: 2, authored: [0, 1], slots: 2...19))
        table.append(RecompileRange(band: 3, authored: [0, 1], slots: 2...19))
        table.append(RecompileRange(band: 4, authored: [0, 1], slots: 2...7))
        table.append(RecompileRange(band: 4, authored: [], slots: 8...11))
        table.append(RecompileRange(band: 4, authored: [], slots: 12...14))
        table.append(RecompileRange(band: 4, authored: [], slots: 15...17))
        table.append(RecompileRange(band: 4, authored: [], slots: 18...19))
        // END RECOMPILE TABLE
        return table
    }()

    /// The model's growths of each whole band (research D2), printed beside the measured count, never asserted.
    static let modelGrowths: [Int] = [1_239, 1_026, 10_325, 16_714, 179_265]

    // MARK: Helpers

    /// The one entry of `entries` with this `authored` flag and `slot` field.
    static func storedEntry(_ entries: [Entry], authored: Bool, slot: Int) throws -> Entry {
        var found: [Entry] = []
        for entry in entries where entry.authored == authored && entry.slot == slot { found.append(entry) }
        try #require(found.count == 1, "\(found.count) stored entries with authored \(authored) slot \(slot)")
        return found[0]
    }

    /// The seen set before slot `slot` was compiled: key and "sf-key" fingerprint of every stored entry of the band
    /// with a lower `slot` field (authored entries hold slots 0 and 1, so they precede every generated slot).
    static func seen(_ entries: [Entry], before slot: Int) -> Set<String> {
        var result: Set<String> = []
        for entry in entries where entry.slot < slot {
            let keys: (key: String, fingerprint: String) = Compiler.seenKeys(of: entry.level)
            result.insert(keys.key)
            result.insert(keys.fingerprint)
        }
        return result
    }

    /// The canonical bytes of `entry`: a one-entry catalog with the standard id and seed.
    static func bytes(_ entry: Entry) -> Data {
        let standard: Manifest = Manifest.standard
        return Curriculum(id: standard.id, seed: standard.seed, entries: [entry], rejections: [:]).encoded()
    }

    /// The growths of one attempt: one for the draft and, unless the draft is refused, one per rule of the dials free
    /// after the prelocks (3 to that power). The draft is drawn again from `seed`.
    static func growths(band: Int, seed: UInt64) -> Int {
        let shape: SnowflakeFoundryBandShape = Manifest.standard.shapes[band]
        var random: SeededRandom = SeededRandom(seed: seed)
        guard case .success = Compiler.draft(shape, random: &random) else { return 1 }
        var rules: Int = 1
        for _ in 0..<(SnowflakeFoundryLevel.dialCount - shape.prelocked.count) { rules *= 3 }
        return 1 + rules
    }

    /// The seed of authored recipe `index` at its search index: derive(derive(S, 1000 + index), search).
    static func authoredSeed(_ index: Int) -> UInt64 {
        let base: UInt64 = SeedDerivation.derive(Manifest.standard.seed, index: UInt64(1_000 + index))
        return SeedDerivation.derive(base, index: UInt64(Manifest.standard.authored[index].search))
    }

    /// The seed of attempt `attempt` of generated slot `slot`: derive(derive(S, 20 · band + slot), attempt).
    static func attemptSeed(band: Int, slot: Int, attempt: Int) -> UInt64 {
        let base: UInt64 = SeedDerivation.derive(Manifest.standard.seed, index: UInt64(20 * band + slot))
        return SeedDerivation.derive(base, index: UInt64(attempt))
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    // MARK: Tests

    /// Each case compiles its entries again, byte for byte equal to the stored ones, and prints `PROBE recompile`.
    @Test(arguments: SnowflakeFoundryRecompileTests.ranges)
    func rangeRecompilesByteForByte(range: RecompileRange) throws {
        let standard: Manifest = Manifest.standard
        let stored: [Entry] = try SnowflakeFoundryCurriculumTests.storedBand(range.band)
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var fresh: [Entry] = []
        var expected: [Entry] = []
        for position in range.authored {
            let index: Int = 2 * range.band + position
            fresh.append(try Compiler.authoredEntry(standard, index: index, seen: Self.seen(stored, before: position)))
            expected.append(try Self.storedEntry(stored, authored: true, slot: position))
        }
        for slot in range.slots {
            let old: Entry = try Self.storedEntry(stored, authored: false, slot: slot)
            let made: Entry = try Compiler.compileSlot(standard, band: range.band, slot: slot,
                                                       seen: Self.seen(stored, before: slot))
            fresh.append(try Compiler.placed(made, manifest: standard, index: old.index))
            expected.append(old)
        }
        let elapsed: String = Self.seconds(clock.now - started)
        try #require(fresh.count == range.authored.count + range.slots.count && fresh.count == expected.count)
        var attempts: Int = 0
        var growths: Int = 0
        for position in 0..<fresh.count {
            let old: Entry = expected[position]
            let same: Bool = Self.bytes(fresh[position]) == Self.bytes(old)
            #expect(same, "\(old.level.id) (slot \(old.slot)) differs from its recompile")
            if !same { print("PROBE recompile-mismatch \(old.level.id) slot \(old.slot) attempt \(old.attempt)") }
            if old.authored {
                attempts += 1
                growths += Self.growths(band: range.band, seed: Self.authoredSeed(2 * range.band + old.slot))
                continue
            }
            attempts += old.attempt + 1
            for attempt in 0...max(0, old.attempt) {
                let seed: UInt64 = Self.attemptSeed(band: range.band, slot: old.slot, attempt: attempt)
                growths += Self.growths(band: range.band, seed: seed)
            }
        }
        var names: String = ""
        for position in range.authored { names += (names.isEmpty ? "" : ",") + String(position) }
        if names.isEmpty { names = "-" }
        let model: String = range.isWholeBand ? " model-growths \(Self.modelGrowths[range.band])" : ""
        print("PROBE recompile band \(range.band) part \(range.label) slots \(range.slots.lowerBound)…"
              + "\(range.slots.upperBound) authored \(names) attempts \(attempts) growths \(growths) seconds \(elapsed)"
              + model)
    }

    /// The table holds nine cases and covers the authored positions 0 and 1 and the generated slots 2 … 19 of every
    /// band exactly once.
    @Test func tableCoversEverySlotOnce() {
        #expect(Self.ranges.count == 9)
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

    /// The whole-band compile of the cheapest band returns the stored entries 0 … 19 byte for byte, in the stored
    /// order, and its rejections are exactly the generated entries' failed attempts (T-R03G2403-070).
    @Test func compileBandReturnsTheStoredBand() throws {
        let stored: [Entry] = try SnowflakeFoundryCurriculumTests.storedBand(0)
        let made: (entries: [Entry], rejections: [String: Int]) = try Compiler.compileBand(Manifest.standard, band: 0)
        try #require(made.entries.count == 20 && stored.count == 20)
        var failed: Int = 0
        for position in 0..<20 {
            #expect(Self.bytes(made.entries[position]) == Self.bytes(stored[position]), "position \(position)")
            if !stored[position].authored { failed += stored[position].attempt }
        }
        var rejected: Int = 0
        for (_, count) in made.rejections { rejected += count }
        #expect(failed > 0 && rejected == failed, "\(rejected) rejections, \(failed) failed attempts")
    }

    /// Places outside the catalog are refused by name in every function that takes one (T-R03G2403-071).
    @Test func placesOutsideTheCatalogAreRefused() throws {
        let standard: Manifest = Manifest.standard
        for band in [-1, 5] {
            #expect(throws: SnowflakeFoundryCurriculumError.shape(band: band, reason: "band"), "compileBand \(band)") {
                _ = try Compiler.compileBand(standard, band: band)
            }
            #expect(throws: SnowflakeFoundryCurriculumError.shape(band: band, reason: "band"), "compileSlot \(band)") {
                _ = try Compiler.compileSlot(standard, band: band, slot: 2, seen: [])
            }
        }
        for slot in [1, 20] {
            #expect(throws: SnowflakeFoundryCurriculumError.shape(band: 0, reason: "position"), "slot \(slot)") {
                _ = try Compiler.compileSlot(standard, band: 0, slot: slot, seen: [])
            }
        }
        let first: Entry = try SnowflakeFoundryCurriculumTests.storedBand(0)[0]
        #expect(throws: SnowflakeFoundryCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.placed(first, manifest: standard, index: 20)
        }
        for index in [-1, 10] {
            #expect(throws: SnowflakeFoundryCurriculumError.recipe(index: index, reason: "band"), "recipe \(index)") {
                _ = try Compiler.authoredEntry(standard, index: index, seen: [])
            }
        }
    }
}
