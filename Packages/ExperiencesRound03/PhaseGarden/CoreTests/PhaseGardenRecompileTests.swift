// PhaseGardenRecompileTests — feature R03-G21-03 T-R03G2103-020 (agent I) (User Story 2; FR-R03G2103-002,
// FR-R03G2103-009, FR-R03G2103-010; SC-R03G2103-004; research D7; contracts/curriculum.md §Tests and §Fixtures;
// analyze A1, A4, A8, A17).
// Every stored entry of the bundled catalog is recompiled byte for byte, in the ``RecompileRange`` cases of
// ``PhaseGardenRecompileTests/ranges`` (each sized to at most 10 s serial; measured by `recompile-measure` with
// `--no-parallel` before the table is fixed, a case over 10 s split further by slot or attempt range):
//   - a whole band through `compileBand`, compared entry by entry in index order;
//   - an authored position p of band b through `checkAuthored` (recipe index 2 · b + p) with the band's stored
//     earlier authored entries as the seen set, the entry rebuilt by `entry` with the recipe's idea and note;
//   - a generation slot s (2 … 19) through `compileSlot` with the band's stored authored entries and stored generated
//     entries of lower `slot` as the seen set (keys and fingerprints through `seenKeys(of:)`), placed at the stored
//     entry's index. The stored entry of slot s is the one whose `slot` field equals s: generated entries are stored in
//     band order (moves, then "pg-key" fingerprint), so never found by index (analyze A1);
//   - an attempt part of one slot through `candidate` with the seeds `derive(derive(S, 20 · band + slot), k)`; the
//     bounds are read at run time from the stored entry's `attempt` a (part p of n covers p · (a + 1) / n …
//     (p + 1) · (a + 1) / n − 1; model a = 1292 gives 0…645 and 646…1292); every part but the last is rejected
//     throughout (reasons counted and printed), the last ends at a with the stored entry.
// Each case compares the canonical bytes (`PhaseGardenCurriculum.encoded()` of a one-entry catalog with the stored id
// and seed) of every recompiled entry with the stored one and prints
//   PROBE recompile band <b> part <label> slots <x>…<y>|- authored <i,…|-> attempts <a> runs <r>|- seconds <t>
// (band an index 0 … 4; attempts = candidate calls, one per authored check; seconds measured, never asserted). The
// counter runs are counted only with `VC_RECOMPILE_RUNS=1` (each attempt's draft and counter replayed from its seed,
// which doubles the cost; production code keeps no counter), else printed "-". Expected entries come from the stored
// resource only (F's `PhaseGardenCurriculumTests.stored`, decoded once per process), never from the model.
// Plain loops and explicit types; no clock value is asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

/// One recompile case: a band, some of its authored positions, a range of its generation slots and, for a single
/// slot, one part of its attempts; `testDescription` "band b part <label>" (contract `curriculum.md` §Fixtures).
struct RecompileRange: Sendable, CustomTestStringConvertible {
    /// One part of a slot's attempts 0 … a, a the stored entry's accepted attempt read at run time: part `index` of
    /// `count` covers index · (a + 1) / count … (index + 1) · (a + 1) / count − 1 (integer division).
    struct AttemptPart: Sendable, Equatable {
        /// The part, 0 ..< count; the last part ends at the accepted attempt.
        let index: Int
        /// The number of equal parts the attempts 0 … a are split into, ≥ 1.
        let count: Int

        /// The attempts of this part when the stored entry was accepted at `accepted`; exact, O(1).
        func bounds(accepted: Int) -> ClosedRange<Int> {
            let total: Int = accepted + 1
            let lower: Int = index * total / count
            let upper: Int = (index + 1) * total / count - 1
            return lower...max(lower, upper)
        }

        /// Whether this is the part that ends at the accepted attempt.
        var isLast: Bool { index == count - 1 }
    }

    /// The band index 0 … 4.
    let band: Int
    /// The authored positions (0, 1) checked, ascending; empty for none.
    let authored: [Int]
    /// The generation slots (2 … 19) recompiled, or nil for none.
    let slots: ClosedRange<Int>?
    /// The attempt part of the single slot in ``slots``, or nil for every attempt (through `compileSlot`).
    let attempts: AttemptPart?

    /// Whether the case is a whole band (authored 0 and 1, slots 2 … 19, every attempt), run through `compileBand`.
    var isWholeBand: Bool {
        authored == [0, 1] && slots == 2...19 && attempts == nil
    }

    /// The part label: "whole", else "a<i>[+<j>]", "s<x>…<y>" (or "s<x>") and "k<p>of<n>" (part p 1-based) joined by
    /// "-", e.g. "a0-s2…7" and "s19-k2of2".
    var label: String {
        if isWholeBand { return "whole" }
        var pieces: [String] = []
        if !authored.isEmpty {
            var names: [String] = []
            for position in authored { names.append(String(position)) }
            pieces.append("a" + names.joined(separator: "+"))
        }
        if let slots {
            if slots.lowerBound == slots.upperBound {
                pieces.append("s\(slots.lowerBound)")
            } else {
                pieces.append("s\(slots.lowerBound)…\(slots.upperBound)")
            }
        }
        if let attempts { pieces.append("k\(attempts.index + 1)of\(attempts.count)") }
        return pieces.joined(separator: "-")
    }

    var testDescription: String { "band \(band) part \(label)" }
}

@Suite struct PhaseGardenRecompileTests {
    typealias Curriculum = PhaseGardenCurriculum
    typealias Manifest = PhaseGardenCurriculumManifest
    typealias Compiler = PhaseGardenCompiler
    typealias Entry = PhaseGardenCurriculumEntry
    typealias Recipe = PhaseGardenRecipe
    typealias Shape = PhaseGardenBandShape
    typealias Failure = PhaseGardenCurriculumError

    // MARK: The recompile table

    // ==== RECOMPILE TABLE (T-R03G2103-020; research D7) — fixed by `recompile-measure` (T-R03G2103-037, 2026-12-26):
    // the provisional {band 4, authored 0, slots 2…7} (9.69 s serial) and {8…9} (10.94 s) were split, giving 16 cases.
    // A case over 10 s serial is split further by slot or attempt range; the table is only split, never merged.
    // `tableCoversEveryEntryOnce` checks the table covers each authored position and slot exactly once.
    /// The recompile cases (contract `curriculum.md` §Fixtures): bands 0 … 2 whole; band 3 {authored 0, slots 2…19}
    /// and {authored 1}; band 4 {authored 0, slots 2…4}, {5…7}, {authored 1}, {8}, {9}, {10…14}, {15…16}, {17}, {18}
    /// and slot 19 in two attempt parts (model: accepted at attempt 1292, so 0…645 and 646…1292).
    static let ranges: [RecompileRange] = {
        var table: [RecompileRange] = []
        // BEGIN RECOMPILE TABLE
        table.append(RecompileRange(band: 0, authored: [0, 1], slots: 2...19, attempts: nil))
        table.append(RecompileRange(band: 1, authored: [0, 1], slots: 2...19, attempts: nil))
        table.append(RecompileRange(band: 2, authored: [0, 1], slots: 2...19, attempts: nil))
        table.append(RecompileRange(band: 3, authored: [0], slots: 2...19, attempts: nil))
        table.append(RecompileRange(band: 3, authored: [1], slots: nil, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [0], slots: 2...4, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 5...7, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [1], slots: nil, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 8...8, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 9...9, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 10...14, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 15...16, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 17...17, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 18...18, attempts: nil))
        table.append(RecompileRange(band: 4, authored: [], slots: 19...19,
                                    attempts: RecompileRange.AttemptPart(index: 0, count: 2)))
        table.append(RecompileRange(band: 4, authored: [], slots: 19...19,
                                    attempts: RecompileRange.AttemptPart(index: 1, count: 2)))
        // END RECOMPILE TABLE
        return table
    }()

    /// The model's accepted attempt of band index 4, slot 19 (out.txt: 1,293 attempts at that slot); printed beside
    /// the stored value, never asserted.
    static let modelLastSlotAttempt: Int = 1_292

    // MARK: Stored catalog helpers

    /// Whether the counter runs are counted (`VC_RECOMPILE_RUNS=1`); otherwise "runs -" is printed.
    static let countsRuns: Bool = ProcessInfo.processInfo.environment["VC_RECOMPILE_RUNS"] == "1"

    /// The stored catalog (F's once-per-process decode), or its load error.
    static func catalog() throws -> Curriculum {
        try PhaseGardenCurriculumTests.stored.get()
    }

    /// The stored entries of `band` in catalog (index) order.
    static func bandEntries(_ catalog: Curriculum, band: Int) -> [Entry] {
        var entries: [Entry] = []
        for entry in catalog.entries where entry.band == band { entries.append(entry) }
        return entries
    }

    /// The one stored entry of `entries` with the given `authored` flag and `slot` field (analyze A1).
    static func storedEntry(_ entries: [Entry], authored: Bool, slot: Int) throws -> Entry {
        var found: [Entry] = []
        for entry in entries where entry.authored == authored && entry.slot == slot { found.append(entry) }
        try #require(found.count == 1, "\(found.count) stored entries with authored \(authored) slot \(slot)")
        return found[0]
    }

    /// The seen set of an authored position: the band's stored authored entries of lower position.
    static func authoredSeen(_ entries: [Entry], position: Int) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries where entry.authored && entry.slot < position {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The seen set of generation slot `slot`: the band's stored authored entries and stored generated entries of
    /// lower `slot` (keys and fingerprints through `seenKeys(of:)`).
    static func slotSeen(_ entries: [Entry], slot: Int) -> Set<String> {
        var seen: Set<String> = []
        for entry in entries where entry.authored || entry.slot < slot {
            for key in Compiler.seenKeys(of: entry) { seen.insert(key) }
        }
        return seen
    }

    /// The canonical bytes of `entry`: `encoded()` of a one-entry catalog with the stored catalog's id and seed.
    static func bytes(_ entry: Entry, catalog: Curriculum) -> Data {
        Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:]).encoded()
    }

    /// `entry` with its `slot` and `attempt` replaced (every other field kept): the attempt-part path builds the entry
    /// from one `candidate` answer, which knows neither its generation slot nor its attempt index.
    static func located(_ entry: Entry, slot: Int, attempt: Int) -> Entry {
        Entry(index: entry.index, band: entry.band, world: entry.world, tier: entry.tier, slot: slot, attempt: attempt,
              authored: entry.authored, level: entry.level, target: entry.target, moves: entry.moves,
              moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work,
              repairs: entry.repairs, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: entry.variety)
    }

    /// The level seed of generation slot `slot` of `band`: `derive(S, 20 · band + slot)`.
    static func levelSeed(band: Int, slot: Int) -> UInt64 {
        SeedDerivation.derive(Manifest.standard.seed, index: UInt64(band * Manifest.perBand + slot))
    }

    /// The seed of authored recipe `index` at search index `search`: `derive(derive(S, 1000 + index), search)`.
    static func authoredSeed(index: Int, search: Int) -> UInt64 {
        let base: UInt64 = SeedDerivation.derive(Manifest.standard.seed,
                                                 index: Compiler.authoredSeedBase + UInt64(index))
        return SeedDerivation.derive(base, index: UInt64(search))
    }

    /// The counter runs of the attempt seeded `seed` (the draft drawn again from a fresh generator, then the counter
    /// at the draft's sync tick + hold, as `settle`); 0 when the draft is refused or syncs below the loop. Cost: one
    /// counter run per counted loop, as the attempt itself.
    static func counterRuns(_ shape: Shape, seed: UInt64) -> Int {
        var random: SeededRandom = SeededRandom(seed: seed)
        switch Compiler.draft(shape, random: &random) {
        case .failure:
            return 0
        case .success(let draft):
            guard draft.syncTick >= shape.loop else { return 0 }
            let found: Compiler.EarliestSync? = Compiler.earliest(draft, horizon: draft.syncTick + draft.sketch.hold)
            return found?.runs ?? 0
        }
    }

    /// The counter runs of generation slot `slot` of `band` over attempts `attempts` (0 when not counted).
    static func slotRuns(band: Int, slot: Int, attempts: ClosedRange<Int>) -> Int {
        guard countsRuns else { return 0 }
        let shape: Shape = Manifest.standard.shapes[band]
        let seed: UInt64 = levelSeed(band: band, slot: slot)
        var runs: Int = 0
        for k in attempts { runs += counterRuns(shape, seed: SeedDerivation.derive(seed, index: UInt64(k))) }
        return runs
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// Reasons and counts as "reason=count" sorted by reason, joined by spaces ("-" when empty).
    static func reasonsText(_ counts: [String: Int]) -> String {
        var parts: [String] = []
        for reason in counts.keys.sorted() { parts.append("\(reason)=\(counts[reason] ?? 0)") }
        return parts.isEmpty ? "-" : parts.joined(separator: " ")
    }

    /// What one case recompiled: entry pairs (fresh, stored) with labels, candidate calls and counter runs.
    struct Outcome {
        var pairs: [(label: String, fresh: Entry, stored: Entry)] = []
        var attempts: Int = 0
        var runs: Int = 0
    }

    // MARK: The parts

    /// Band `band` whole through `compileBand`, paired with the stored band in index order.
    static func wholeBand(_ band: Int, entries: [Entry], into outcome: inout Outcome) throws {
        let fresh: [Entry] = try Compiler.compileBand(Manifest.standard, band: band)
        try #require(fresh.count == entries.count, "band \(band): \(fresh.count) fresh, \(entries.count) stored")
        for offset in 0..<fresh.count {
            outcome.pairs.append((label: "index \(entries[offset].index)", fresh: fresh[offset],
                                  stored: entries[offset]))
        }
        let shape: Shape = Manifest.standard.shapes[band]
        for entry in entries {
            if entry.authored {
                outcome.attempts += 1
                if countsRuns {
                    let index: Int = band * Manifest.authoredPerBand + entry.slot
                    let search: Int = Manifest.standard.authored[index].search
                    outcome.runs += counterRuns(shape, seed: authoredSeed(index: index, search: search))
                }
            } else {
                outcome.attempts += entry.attempt + 1
                outcome.runs += slotRuns(band: band, slot: entry.slot, attempts: 0...entry.attempt)
            }
        }
    }

    /// Authored position `position` of `band` through `checkAuthored` with the band's stored earlier authored entries
    /// as the seen set; the entry built by `entry` at the stored index with the recipe's idea and note.
    static func authoredPart(band: Int, position: Int, entries: [Entry], into outcome: inout Outcome) throws {
        let stored: Entry = try storedEntry(entries, authored: true, slot: position)
        let index: Int = band * Manifest.authoredPerBand + position
        let recipe: Recipe = Manifest.standard.authored[index]
        var seen: Set<String> = authoredSeen(entries, position: position)
        let accepted: Compiler.Accepted = try Compiler.checkAuthored(recipe, index: index, manifest: Manifest.standard,
                                                                     seen: &seen)
        let fresh: Entry = try Compiler.entry(Manifest.standard, band: band, index: stored.index, accepted: accepted,
                                              idea: recipe.idea, note: recipe.note,
                                              varieties: Compiler.varieties(Manifest.standard))
        outcome.pairs.append((label: "authored \(position)", fresh: fresh, stored: stored))
        outcome.attempts += 1
        if countsRuns {
            outcome.runs += counterRuns(Manifest.standard.shapes[band],
                                        seed: authoredSeed(index: index, search: recipe.search))
        }
    }

    /// Generation slot `slot` of `band` through `compileSlot` with the stored seen set, placed at the stored index.
    static func slotPart(band: Int, slot: Int, entries: [Entry], into outcome: inout Outcome) throws {
        let stored: Entry = try storedEntry(entries, authored: false, slot: slot)
        let seen: Set<String> = slotSeen(entries, slot: slot)
        let compiled: Entry = try Compiler.compileSlot(Manifest.standard, band: band, slot: slot, seen: seen)
        let fresh: Entry = try Compiler.placed(compiled, manifest: Manifest.standard, index: stored.index)
        outcome.pairs.append((label: "slot \(slot)", fresh: fresh, stored: stored))
        outcome.attempts += stored.attempt + 1
        outcome.runs += slotRuns(band: band, slot: slot, attempts: 0...stored.attempt)
    }

    /// One attempt part of generation slot `slot` of `band` through `candidate`: every attempt of a part before the
    /// last is rejected; the last part's attempts are rejected up to the stored attempt, which is accepted and gives
    /// the stored entry.
    static func attemptPart(band: Int, slot: Int, part: RecompileRange.AttemptPart, entries: [Entry],
                            into outcome: inout Outcome) throws {
        let stored: Entry = try storedEntry(entries, authored: false, slot: slot)
        let bounds: ClosedRange<Int> = part.bounds(accepted: stored.attempt)
        print("PROBE recompile-attempts band \(band) slot \(slot) part \(part.index + 1)of\(part.count) "
              + "attempts \(bounds.lowerBound)…\(bounds.upperBound) accepted \(stored.attempt)"
              + (band == 4 && slot == 19 ? " model \(modelLastSlotAttempt)" : ""))
        let shape: Shape = Manifest.standard.shapes[band]
        let seen: Set<String> = slotSeen(entries, slot: slot)
        let seed: UInt64 = levelSeed(band: band, slot: slot)
        var rejections: [String: Int] = [:]
        var accepted: Compiler.Accepted? = nil
        for k in bounds {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(seed, index: UInt64(k)))
            let answer: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: band, random: &random, seen: seen)
            outcome.attempts += 1
            if countsRuns { outcome.runs += counterRuns(shape, seed: SeedDerivation.derive(seed, index: UInt64(k))) }
            switch answer {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                #expect(part.isLast && k == stored.attempt, "band \(band) slot \(slot) accepted at attempt \(k)")
                accepted = found.value
            }
            if accepted != nil { break }
        }
        print("PROBE recompile-rejections band \(band) slot \(slot) part \(part.index + 1)of\(part.count) "
              + reasonsText(rejections))
        var rejected: Int = 0
        for (_, count) in rejections { rejected += count }
        if !part.isLast {
            #expect(rejected == bounds.count, "band \(band) slot \(slot): every attempt of \(bounds) is rejected")
            return
        }
        #expect(rejected == stored.attempt - bounds.lowerBound, "band \(band) slot \(slot) rejections")
        let value: Compiler.Accepted = try #require(accepted, "band \(band) slot \(slot): no accepted attempt")
        let built: Entry = try Compiler.entry(Manifest.standard, band: band, index: stored.index, accepted: value,
                                              idea: nil, note: nil, varieties: Compiler.varieties(Manifest.standard))
        let fresh: Entry = located(built, slot: slot, attempt: stored.attempt)
        outcome.pairs.append((label: "slot \(slot) attempt \(stored.attempt)", fresh: fresh, stored: stored))
    }

    // MARK: Tests

    /// Each case recompiles its entries byte for byte equal to the stored ones (FR-R03G2103-010, SC-R03G2103-004)
    /// and prints `PROBE recompile …` with its serial or parallel seconds (never asserted).
    @Test(arguments: PhaseGardenRecompileTests.ranges)
    func rangeRecompilesByteForByte(range: RecompileRange) throws {
        let catalog: Curriculum = try Self.catalog()
        let entries: [Entry] = Self.bandEntries(catalog, band: range.band)
        try #require(entries.count == Manifest.perBand, "band \(range.band) has \(entries.count) stored entries")
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        var outcome: Outcome = Outcome()
        if range.isWholeBand {
            try Self.wholeBand(range.band, entries: entries, into: &outcome)
        } else {
            for position in range.authored {
                try Self.authoredPart(band: range.band, position: position, entries: entries, into: &outcome)
            }
            if let slots = range.slots {
                if let part = range.attempts {
                    try #require(slots.count == 1, "an attempt part names one slot, not \(slots)")
                    try Self.attemptPart(band: range.band, slot: slots.lowerBound, part: part, entries: entries,
                                         into: &outcome)
                } else {
                    for slot in slots {
                        try Self.slotPart(band: range.band, slot: slot, entries: entries, into: &outcome)
                    }
                }
            }
        }
        let elapsed: String = Self.seconds(clock.now - started)
        for pair in outcome.pairs {
            let equal: Bool = Self.bytes(pair.fresh, catalog: catalog) == Self.bytes(pair.stored, catalog: catalog)
            #expect(equal, "band \(range.band) \(pair.label) (\(pair.stored.level.id)) differs from its recompile")
            if !equal { print("PROBE recompile-mismatch band \(range.band) \(pair.label) \(pair.stored.level.id)") }
        }
        var slotText: String = "-"
        if let slots = range.slots { slotText = "\(slots.lowerBound)…\(slots.upperBound)" }
        if range.isWholeBand { slotText = "0…19" }
        var authoredNames: [String] = []
        for position in range.authored { authoredNames.append(String(position)) }
        let authoredText: String = authoredNames.isEmpty ? "-" : authoredNames.joined(separator: ",")
        let runsText: String = Self.countsRuns ? String(outcome.runs) : "-"
        print("PROBE recompile band \(range.band) part \(range.label) slots \(slotText) authored \(authoredText) "
              + "attempts \(outcome.attempts) runs \(runsText) seconds \(elapsed)")
    }

    /// The table (fixed by `recompile-measure`, 16 cases) covers every band's authored positions 0 and 1 and generation
    /// slots 2 … 19 exactly once, and the attempt parts of a slot are parts 0 ..< n of one count n, each once.
    @Test func tableCoversEveryEntryOnce() {
        var covered: [[Int]] = []
        var parts: [[Int: [Int]]] = []
        for _ in 0..<Manifest.bandCount {
            covered.append([Int](repeating: 0, count: Manifest.perBand))
            parts.append([:])
        }
        for range in Self.ranges {
            #expect(range.band >= 0 && range.band < Manifest.bandCount, "\(range.testDescription)")
            guard range.band >= 0 && range.band < Manifest.bandCount else { continue }
            for position in range.authored {
                #expect(position >= 0 && position < Manifest.authoredPerBand, "\(range.testDescription)")
                if position >= 0 && position < Manifest.authoredPerBand { covered[range.band][position] += 1 }
            }
            guard let slots = range.slots else {
                #expect(range.attempts == nil, "\(range.testDescription): an attempt part needs a slot")
                continue
            }
            #expect(slots.lowerBound >= Manifest.authoredPerBand && slots.upperBound < Manifest.perBand,
                    "\(range.testDescription)")
            if let part = range.attempts {
                #expect(slots.count == 1 && part.count >= 1 && part.index >= 0 && part.index < part.count,
                        "\(range.testDescription)")
                parts[range.band][slots.lowerBound, default: []].append(part.index * 1_000 + part.count)
                continue
            }
            for slot in slots where slot >= Manifest.authoredPerBand && slot < Manifest.perBand {
                covered[range.band][slot] += 1
            }
        }
        for band in 0..<Manifest.bandCount {
            for (slot, codes) in parts[band] {
                let count: Int = codes.isEmpty ? 0 : codes[0] % 1_000
                var expected: [Int] = []
                for index in 0..<count { expected.append(index * 1_000 + count) }
                #expect(codes.sorted() == expected, "band \(band) slot \(slot) attempt parts \(codes.sorted())")
                if slot >= Manifest.authoredPerBand && slot < Manifest.perBand { covered[band][slot] += 1 }
            }
            for position in 0..<Manifest.perBand {
                let times: Int = covered[band][position]
                #expect(times == 1, "band \(band) position \(position) covered \(times) times")
            }
        }
    }
}
