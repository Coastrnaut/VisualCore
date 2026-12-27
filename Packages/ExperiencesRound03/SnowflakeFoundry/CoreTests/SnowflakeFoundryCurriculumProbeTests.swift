// SnowflakeFoundryCurriculumProbeTests — feature R03-G24-03 T-R03G2403-027, 028 and 033 (agent H) (FR-R03G2403-004,
// -009, -010; SC-R03G2403-009; research D6, D9; plan §Probe lines; contracts/compiler.md §Tests). Modelled on Phase
// Garden's probe and `writeCurriculum` (R03-G21-03).
//
// `probe(range:)` draws attempts of one band through the compiler's own `candidate` with an empty seen set. Attempt k
// of band index b (0 … 4; the spec's band b + 1) uses `SeededRandom(seed: derive(0x2403 ^ (b + 1), k))`. Its mode is
// read from the environment once per process; neither mode reads the stored catalog:
// - CI mode (default): attempts 0 … 99 of every band. Attempts equal accepted plus rejections, every reason is named,
//   and every accepted level keeps its band's shape. The counts are printed, not compared.
// - Full mode (`VC_PROBE_FULL=1`): 1,000 attempts per band in 13 attempt ranges. The same checks, and every count
//   equals its model row; the model's counts are printed on the same line.
//
// Each case prints (seconds printed, never asserted; `probeLinesHoldEveryField` checks the builders):
//   PROBE band <b> mode ci|full range <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>…
//   moves <m>=<count>… locks <l>=<count>… growths <g> seconds <t> [model accepted <n> rejections … growths <g>]
//
// Growths are derived from each attempt's outcome, without a counter in the compiler: a `mould` attempt grows nothing,
// a `bare` one grows its hidden rule, any other also every rule over the dials that are free after the pre-locks.
//
// `writeCurriculum` returns at once unless `VC_WRITE_CURRICULUM=1`. With it the test compiles the standard manifest
// band by band (for the per-band figures) and then whole, requires both to agree, prints the lines of plan §Probe
// lines and writes the canonical bytes to `Core/Resources/SnowflakeFoundryCurriculum.json`, found from `#filePath` and
// never printed. This is the only way the stored resource is made, and the one case exempt from the 10 s rule.
//
// `loadSeconds` times one `load()`; it returns at once in full mode, which runs before the resource exists.
// `compileSecondsRelease` compiles the whole catalog only in a release build.
//
// Model values come from the lead's independent model (`g2403`, prediction digest 9e69f069…) and are marked `MODEL:`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SnowflakeFoundryCore

@Suite struct SnowflakeFoundryCurriculumProbeTests {
    typealias Compiler = SnowflakeFoundryCompiler
    typealias Manifest = SnowflakeFoundryCurriculumManifest
    typealias Shape = SnowflakeFoundryBandShape
    typealias Entry = SnowflakeFoundryCurriculumEntry

    /// One probe case: a band index, its attempts `first … last` and, in full mode, the model's counts.
    struct ProbeRange: Sendable, CustomTestStringConvertible {
        let band: Int
        let first: Int
        let last: Int
        /// "accepted <n> rejections … moves … locks … growths <g>"; nil in CI mode.
        let model: String?

        var testDescription: String { "band \(band) attempts \(first)…\(last)" }
    }

    /// True under `VC_PROBE_FULL=1`.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// Every rejection reason of the compiler (contract §Internal surface and the shared acceptance).
    static let namedReasons: Set<String> = ["mould", "bare", "ambiguous", "walk", "invalidLevel", "outOfBand",
                                            "trivial", "unsolvable", "undecided", "uncertified", "targetFails",
                                            "overBudget", "noContrast", "unverified", "untaught", "duplicate"]

    /// The CI ranges: 100 attempts per band, band index 4 in two halves (the whole read 11.97 s alone on 2026-12-27).
    static let ciRanges: [ProbeRange] = [
        ProbeRange(band: 0, first: 0, last: 99, model: nil), ProbeRange(band: 1, first: 0, last: 99, model: nil),
        ProbeRange(band: 2, first: 0, last: 99, model: nil), ProbeRange(band: 3, first: 0, last: 99, model: nil),
        ProbeRange(band: 4, first: 0, last: 49, model: nil), ProbeRange(band: 4, first: 50, last: 99, model: nil),
    ]

    /// The full ranges (MODEL: research D9's table; moves, locks and growths from the same model run).
    static let fullRanges: [ProbeRange] = [
        ProbeRange(band: 0, first: 0, last: 999, model: "accepted 198 rejections bare=674 untaught=128"
                   + " moves 1=172 2=26 locks 3=5 4=62 5=131 growths 9802"),
        ProbeRange(band: 1, first: 0, last: 999, model: "accepted 243 rejections ambiguous=37 bare=635"
                   + " invalidLevel=13 outOfBand=72 moves 2=221 3=22 locks 3=145 4=98 growths 10855"),
        ProbeRange(band: 2, first: 0, last: 999, model: "accepted 144 rejections ambiguous=84 bare=638"
                   + " invalidLevel=9 outOfBand=125 moves 3=132 4=12 locks 1=52 2=49 3=43 growths 88966"),
        ProbeRange(band: 3, first: 0, last: 499, model: "accepted 38 rejections ambiguous=37 bare=308"
                   + " invalidLevel=2 outOfBand=115 moves 4=35 5=3 locks 1=27 2=11 growths 47156"),
        ProbeRange(band: 3, first: 500, last: 999, model: "accepted 37 rejections ambiguous=44 bare=290"
                   + " invalidLevel=3 outOfBand=126 moves 4=34 5=3 locks 1=30 2=7 growths 51530"),
        ProbeRange(band: 4, first: 0, last: 124, model: "accepted 1 rejections ambiguous=26 bare=69 outOfBand=29"
                   + " moves 5=1 locks 1=1 growths 40949"),
        ProbeRange(band: 4, first: 125, last: 249, model: "accepted 5 rejections ambiguous=13 bare=86 outOfBand=21"
                   + " moves 5=5 locks 0=3 1=2 growths 28556"),
        ProbeRange(band: 4, first: 250, last: 374, model: "accepted 7 rejections ambiguous=19 bare=70 outOfBand=29"
                   + " moves 5=7 locks 0=3 1=4 growths 40220"),
        ProbeRange(band: 4, first: 375, last: 499, model: "accepted 5 rejections ambiguous=19 bare=74 outOfBand=27"
                   + " moves 5=5 locks 0=3 1=2 growths 37304"),
        ProbeRange(band: 4, first: 500, last: 624, model: "accepted 0 rejections ambiguous=15 bare=77 outOfBand=33"
                   + " moves none locks none growths 35117"),
        ProbeRange(band: 4, first: 625, last: 749, model: "accepted 3 rejections ambiguous=12 bare=84 outOfBand=26"
                   + " moves 5=3 locks 0=3 growths 30014"),
        ProbeRange(band: 4, first: 750, last: 874, model: "accepted 7 rejections ambiguous=17 bare=81 outOfBand=20"
                   + " moves 5=6 6=1 locks 0=2 1=5 growths 32201"),
        ProbeRange(band: 4, first: 875, last: 999, model: "accepted 3 rejections ambiguous=9 bare=83 outOfBand=30"
                   + " moves 5=2 6=1 locks 0=2 1=1 growths 30743"),
    ]

    /// The ranges of the mode in force.
    static let ranges: [ProbeRange] = isFull ? fullRanges : ciRanges

    /// MODEL: the catalog digest (a labelled model constant, never a pin).
    static let modelDigest: String = "b1f4607195e45f4ed73c4fb5730b20a8dd17de59838fc82cfb624d524ab5aa02"

    /// MODEL: the compile per band index (out.txt "## catalog": generated attempts, growths with each authored recipe
    /// built once, rejections).
    static let modelCompile: [String] = [
        "attempts 103 growths 1239 rejections bare=63 untaught=22",
        "attempts 106 growths 1026 rejections ambiguous=6 bare=74 invalidLevel=1 outOfBand=7",
        "attempts 117 growths 10325 rejections ambiguous=13 bare=77 invalidLevel=1 outOfBand=8",
        "attempts 188 growths 16714 rejections ambiguous=8 bare=122 outOfBand=40",
        "attempts 658 growths 179265 rejections ambiguous=89 bare=415 invalidLevel=2 outOfBand=134",
    ]

    /// The counts of one probe case.
    struct Tally {
        var attempts: Int = 0
        var accepted: Int = 0
        var rejections: [String: Int] = [:]
        var moves: [Int: Int] = [:]
        var locks: [Int: Int] = [:]
        var growths: Int = 0
        var time: Duration = .zero

        /// "accepted <n> rejections … moves … locks … growths <g>".
        var counts: String {
            "accepted \(accepted) rejections \(pairs(rejections)) moves \(pairs(moves)) locks \(pairs(locks))"
                + " growths \(growths)"
        }
    }

    // MARK: Helpers

    /// "<key>=<count>" pairs with ascending keys; "none" when empty.
    static func pairs<Key: Comparable & Hashable>(_ counts: [Key: Int]) -> String {
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key)=\(counts[key] ?? 0)") }
        return parts.isEmpty ? "none" : parts.joined(separator: " ")
    }

    /// The sum of the counts.
    static func total(_ counts: [String: Int]) -> Int {
        var sum: Int = 0
        for count in counts.values { sum += count }
        return sum
    }

    /// Seconds of `duration` with `digits` decimals.
    static func seconds(_ duration: Duration, digits: Int = 2) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.\(digits)f", value)
    }

    /// The growths of one attempt that ended with `reason` (nil: accepted); see the file header.
    static func growths(_ shape: Shape, reason: String?) -> Int {
        if reason == "mould" { return 0 }
        if reason == "bare" { return 1 }
        var rules: Int = 1
        for _ in 0..<(6 - shape.prelocked.count) { rules *= 3 }
        return 1 + rules
    }

    /// The `PROBE band` line of one case.
    static func line(_ range: ProbeRange, mode: String, tally: Tally) -> String {
        "PROBE band \(range.band) mode \(mode) range \(range.first)…\(range.last) attempts \(tally.attempts)"
            + " \(tally.counts) seconds \(seconds(tally.time))" + (range.model.map { " model " + $0 } ?? "")
    }

    /// The `PROBE compile band` line of one band of the write path.
    static func compileLine(band: Int, time: Duration, attempts: Int, growths: Int,
                            rejections: [String: Int]) -> String {
        "PROBE compile band \(band) seconds \(seconds(time)) attempts \(attempts) growths \(growths)"
            + " rejections \(pairs(rejections))"
    }

    /// Records an issue unless `fields` occur in `text` in this order.
    static func expectFields(_ fields: [String], in text: String) {
        var from: String.Index = text.startIndex
        for field in fields {
            guard let found = text.range(of: field, range: from..<text.endIndex) else {
                Issue.record("field \"\(field)\" missing or out of order in \(text)")
                return
            }
            from = found.upperBound
        }
    }

    /// The resource beside this test folder: `Core/Resources/SnowflakeFoundryCurriculum.json`.
    static func resourceURL() -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core").appendingPathComponent("Resources")
            .appendingPathComponent(SnowflakeFoundryCurriculum.resourceName + ".json")
    }

    // MARK: T-027 — the probe

    @Test(arguments: SnowflakeFoundryCurriculumProbeTests.ranges)
    func probe(range: ProbeRange) {
        let shape: Shape = Manifest.standard.shapes[range.band]
        let base: UInt64 = 0x2403 ^ UInt64(range.band + 1)
        var tally: Tally = Tally()
        for attempt in range.first...range.last {
            let label: String = "band \(range.band) attempt \(attempt)"
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(attempt)))
            let begin: ContinuousClock.Instant = ContinuousClock.now
            let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: range.band, random: &random, seen: [])
            tally.time += ContinuousClock.now - begin
            tally.attempts += 1
            switch result {
            case .failure(let rejection):
                tally.rejections[rejection.reason, default: 0] += 1
                tally.growths += Self.growths(shape, reason: rejection.reason)
                #expect(Self.namedReasons.contains(rejection.reason), "\(label): \(rejection.reason)")
            case .success(let found):
                let accepted: Compiler.Accepted = found.value
                let moves: Int = accepted.witness.moves.count
                tally.accepted += 1
                tally.moves[moves, default: 0] += 1
                tally.locks[accepted.level.locked.count, default: 0] += 1
                tally.growths += Self.growths(shape, reason: nil)
                #expect(shape.moves.contains(moves) && accepted.witness.solutionCount == 1, "\(label) witness")
                #expect(accepted.level.locked.count == shape.prelocked.count + accepted.repairs, "\(label) locks")
                #expect(accepted.level.locked.count <= shape.mostLocked, "\(label) most locks")
            }
        }
        print(Self.line(range, mode: Self.isFull ? "full" : "ci", tally: tally))
        #expect(tally.attempts == range.last - range.first + 1)
        #expect(tally.attempts == tally.accepted + Self.total(tally.rejections))
        if let model = range.model { #expect(tally.counts == model, "\(range.testDescription) against the model") }
    }

    @Test func fullRangesCoverEveryAttemptOnce() {
        for band in 0..<Manifest.bandCount {
            var next: Int = 0
            for range in Self.fullRanges where range.band == band {
                #expect(range.first == next && range.model != nil, "\(range.testDescription)")
                next = range.last + 1
            }
            #expect(next == 1_000, "band \(band)")
        }
        #expect(Self.fullRanges.count == 13)
    }

    @Test func probeLinesHoldEveryField() {
        let fields: [String] = ["PROBE band 3 ", "mode ", " range 500…999 ", "attempts ", " accepted ", " rejections ",
                                " moves ", " locks ", " growths ", " seconds "]
        var tally: Tally = Tally()
        tally.rejections = ["bare": 2, "ambiguous": 1]
        tally.moves = [5: 1, 4: 2]
        let ci: ProbeRange = ProbeRange(band: 3, first: 500, last: 999, model: nil)
        let ciLine: String = Self.line(ci, mode: "ci", tally: tally)
        Self.expectFields(fields, in: ciLine)
        #expect(ciLine.contains(" mode ci "))
        #expect(ciLine.contains("rejections ambiguous=1 bare=2 moves 4=2 5=1 locks none"))
        #expect(!ciLine.contains("model"))
        let fullLine: String = Self.line(Self.fullRanges[4], mode: "full", tally: tally)
        Self.expectFields(fields + [" model accepted 37 ", "rejections ambiguous=44 ", " growths 51530"], in: fullLine)
        let compile: String = Self.compileLine(band: 4, time: .zero, attempts: 658, growths: 179_265,
                                               rejections: ["bare": 415])
        Self.expectFields(["PROBE compile band 4 ", "seconds 0.00 ", "attempts 658 ", "growths 179265 ",
                           "rejections bare=415"], in: compile)
    }

    // MARK: T-028 — the write path

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        let manifest: Manifest = Manifest.standard
        var entries: [Entry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<Manifest.bandCount {
            let shape: Shape = manifest.shapes[band]
            let begin: ContinuousClock.Instant = ContinuousClock.now
            let made: (entries: [Entry], rejections: [String: Int]) = try Compiler.compileBand(manifest, band: band)
            let time: Duration = ContinuousClock.now - begin
            // Every entry was accepted once: the generated ones after their rejections, the authored ones at `search`.
            var growths: Int = made.entries.count * Self.growths(shape, reason: nil)
            for (reason, count) in made.rejections {
                growths += count * Self.growths(shape, reason: reason)
                rejections[reason, default: 0] += count
            }
            let attempts: Int = Manifest.perBand - Manifest.authoredPerBand + Self.total(made.rejections)
            print(Self.compileLine(band: band, time: time, attempts: attempts, growths: growths,
                                   rejections: made.rejections) + " model " + Self.modelCompile[band])
            entries += made.entries
        }
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let catalog: SnowflakeFoundryCurriculum = try Compiler.compile(manifest)
        print("PROBE compile seconds \(Self.seconds(ContinuousClock.now - begin)) entries \(catalog.entries.count)")
        try #require(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        try #require(catalog.entries == entries && catalog.rejections == rejections, "whole and band compiles differ")

        print("PROBE curriculum-digest \(catalog.digest)")
        print("PROBE curriculum-model-digest \(catalog.digest == Self.modelDigest ? "equal" : "differ")")
        for entry in catalog.entries {
            print("PROBE curriculum-line \(entry.index) \(entry.level.fingerprint) \(entry.moveCount)"
                  + " \(entry.target.line)")
        }
        let data: Data = catalog.encoded()
        print("PROBE resource-bytes \(data.count)")
        try data.write(to: Self.resourceURL())
    }

    // MARK: T-033 — load and release compile times

    @Test func loadSeconds() throws {
        // `probe-full` runs on the `{}` bootstrap, where `load()` throws `resource`.
        guard !Self.isFull else { return }
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let catalog: SnowflakeFoundryCurriculum = try SnowflakeFoundryCurriculum.load()
        let time: Duration = ContinuousClock.now - begin
        #expect(!catalog.entries.isEmpty)
        print("PROBE load-seconds \(Self.seconds(time, digits: 3))")
    }

    @Test func compileSecondsRelease() throws {
        #if !DEBUG
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let catalog: SnowflakeFoundryCurriculum = try SnowflakeFoundryCompiler.compile(Manifest.standard)
        let time: Duration = ContinuousClock.now - begin
        #expect(!catalog.entries.isEmpty)
        print("PROBE compile-seconds-release \(Self.seconds(time))")
        #endif
    }
}
