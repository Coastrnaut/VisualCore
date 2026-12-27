// AuroraGeodeProbeTests — feature R03-G23-03 T-R03G2303-015 and 017 (agent B) (FR-R03G2303-004, 010, 011;
// SC-R03G2303-007; contracts/compiler.md §Fixtures, contracts/catalog-resource.md §Writing, plan §Probe lines).
//
// `probe(range:)` draws attempt k of band index b (0-based) from `SeededRandom(seed: derive(0x2303 ^ b, k))` through
// the compiler's own `candidate`, with an empty seen set and no goals, and asserts the accepted count and every
// rejection count of the lead's model (MODEL; private scripts g2303). It has two modes, chosen by the environment once
// per process: CI mode (default; `probe`, `host-core*`) runs attempts 0 … 99 of each band; full mode
// (`VC_PROBE_FULL=1`; `probe-full`) runs 1,000 attempts per band in ten cases, because whole bands 3, 4 and 5 pass 10 s
// serial. Each case prints one line, the band as its 0-based index:
//
//   PROBE geode band=<b> range=<first>…<last> accepted=<n> <reason>=<n> …
//
// Two tool tests compile the whole catalog and return at once in every normal run:
// - `writeCurriculum`, only under `VC_WRITE_CURRICULUM=1` (`resource-write`, run alone), prints one line per filled
//   slot and per band, the digest, whether the model's is equal and the byte count, and writes the canonical bytes to
//   `Core/Resources/AuroraGeodeCurriculum.json` beside this directory (found from `#filePath`, never printed). It is
//   the only way the stored resource is made; it writes on a differing digest too, for a comparison.
// - `compileTimeOfTheCatalog`, only under `VC_PROBE_FULL=1`, prints the line of each band.
// Seconds are printed, never asserted; the clock is read here, in the observer closure, not by the compiler.
//
// `AuroraGeodeCurriculumTests.modelCatalogDigest` (agent C's file) is the model's digest. Declared here: `ProbeRange`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// One probe case: a band, its attempts and the model's counts.
struct ProbeRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The attempt indices, both ends included.
    let attempts: ClosedRange<Int>
    /// The accepted attempts (MODEL).
    let accepted: Int
    /// The refused attempts by reason (MODEL).
    let rejections: [String: Int]

    var testDescription: String { "band index \(band) attempts \(attempts.lowerBound)…\(attempts.upperBound)" }

    /// CI mode: attempts 0 … 99 of every band.
    static let ci: [ProbeRange] = [
        ProbeRange(band: 0, attempts: 0...99, accepted: 12, rejections: ["ambiguous": 87, "outOfBand": 1]),
        ProbeRange(band: 1, attempts: 0...99, accepted: 12,
                   rejections: ["ambiguous": 83, "outOfBand": 4, "untaught": 1]),
        ProbeRange(band: 2, attempts: 0...99, accepted: 12,
                   rejections: ["ambiguous": 57, "outOfBand": 28, "untaught": 3]),
        ProbeRange(band: 3, attempts: 0...99, accepted: 6,
                   rejections: ["ambiguous": 46, "invalidLevel": 1, "outOfBand": 33, "shape": 14]),
        ProbeRange(band: 4, attempts: 0...99, accepted: 1, rejections: ["ambiguous": 78, "outOfBand": 21]),
    ]

    /// Full mode: the ten cases of §Fixtures.
    static let full: [ProbeRange] = [
        ProbeRange(band: 0, attempts: 0...999, accepted: 92,
                   rejections: ["ambiguous": 900, "invalidLevel": 3, "outOfBand": 5]),
        ProbeRange(band: 1, attempts: 0...999, accepted: 57,
                   rejections: ["ambiguous": 885, "outOfBand": 45, "untaught": 13]),
        ProbeRange(band: 2, attempts: 0...249, accepted: 30,
                   rejections: ["ambiguous": 146, "invalidLevel": 1, "outOfBand": 65, "untaught": 8]),
        ProbeRange(band: 2, attempts: 250...499, accepted: 18,
                   rejections: ["ambiguous": 159, "invalidLevel": 4, "outOfBand": 68, "untaught": 1]),
        ProbeRange(band: 2, attempts: 500...749, accepted: 29,
                   rejections: ["ambiguous": 148, "outOfBand": 69, "untaught": 4]),
        ProbeRange(band: 2, attempts: 750...999, accepted: 22,
                   rejections: ["ambiguous": 167, "invalidLevel": 2, "outOfBand": 53, "untaught": 6]),
        ProbeRange(band: 3, attempts: 0...499, accepted: 21,
                   rejections: ["ambiguous": 253, "invalidLevel": 7, "outOfBand": 159, "shape": 60]),
        ProbeRange(band: 3, attempts: 500...999, accepted: 17,
                   rejections: ["ambiguous": 265, "invalidLevel": 3, "outOfBand": 154, "shape": 59, "untaught": 2]),
        ProbeRange(band: 4, attempts: 0...499, accepted: 8,
                   rejections: ["ambiguous": 364, "invalidLevel": 4, "outOfBand": 124]),
        ProbeRange(band: 4, attempts: 500...999, accepted: 6,
                   rejections: ["ambiguous": 384, "invalidLevel": 1, "outOfBand": 109]),
    ]
}

@Suite struct AuroraGeodeProbeTests {
    typealias Compiler = AuroraGeodeCompiler
    typealias Manifest = AuroraGeodeCurriculumManifest

    /// True under `VC_PROBE_FULL=1`.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// The cases of the mode in force.
    static let cases: [ProbeRange] = isFull ? ProbeRange.full : ProbeRange.ci

    /// Every reason a candidate can be refused for (data-model.md §Rejection reasons).
    static let reasons: Set<String> = ["shape", "invalidLevel", "targetFails", "ambiguous", "walk", "outOfBand",
                                       "trivial", "unsolvable", "undecided", "uncertified", "overBudget",
                                       "noContrast", "unverified", "untaught", "duplicate", "repeatGoal"]

    /// What one band of a whole compile reported.
    struct BandReport {
        /// The attempts of the generated slots, the accepted ones included.
        var attempts: Int = 0
        /// The solver runs.
        var solves: Int = 0
        /// Their work.
        var work: Int = 0
        /// The calls of `exits` made by the placement counter.
        var exits: Int = 0
        /// The solver runs whose count equals the counter's.
        var agree: Int = 0
        /// The time from the band's start to its report.
        var time: Duration = .zero
    }

    // MARK: Lines

    /// Seconds with two decimals.
    static func seconds(_ duration: Duration) -> String {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        let value: Double = Double(parts.seconds) + Double(parts.attoseconds) / 1e18
        return String(format: "%.2f", value)
    }

    /// The line of one probe case; the reasons sorted.
    static func probeLine(band: Int, attempts: ClosedRange<Int>, accepted: Int, rejections: [String: Int]) -> String {
        var line: String = "PROBE geode band=\(band) range=\(attempts.lowerBound)…\(attempts.upperBound)"
        line += " accepted=\(accepted)"
        for reason in rejections.keys.sorted() { line += " \(reason)=\(rejections[reason] ?? 0)" }
        return line
    }

    /// The line of one filled slot.
    static func slotLine(band: Int, slot: Int, attempt: Int, time: Duration) -> String {
        "PROBE geode slot band=\(band) slot=\(slot) attempt=\(attempt) seconds=\(seconds(time))"
    }

    /// The line of one compiled band.
    static func compileLine(band: Int, report: BandReport) -> String {
        var line: String = "PROBE geode compile band=\(band) attempts=\(report.attempts) solves=\(report.solves)"
        line += " work=\(report.work) exits=\(report.exits) agree=\(report.agree) seconds=\(seconds(report.time))"
        return line
    }

    /// The names of the "name=value" fields of a line, in order.
    static func fields(_ line: String) -> [String] {
        var names: [String] = []
        for part in line.split(separator: " ") {
            let halves: [Substring] = part.split(separator: "=", omittingEmptySubsequences: false)
            if halves.count == 2 && !halves[1].isEmpty { names.append(String(halves[0])) }
        }
        return names
    }

    // MARK: The probe

    @Test(arguments: AuroraGeodeProbeTests.cases)
    func probe(range: ProbeRange) {
        let shape: AuroraGeodeBandShape = Manifest.standard.shapes[range.band]
        var accepted: Int = 0
        var rejections: [String: Int] = [:]
        for attempt in range.attempts {
            let seed: UInt64 = SeedDerivation.derive(0x2303 ^ UInt64(range.band), index: UInt64(attempt))
            var random: SeededRandom = SeededRandom(seed: seed)
            let result: Compiler.Candidate = Compiler.candidate(
                shape, band: range.band, random: &random, seen: [], goals: [:],
                observe: { (_: Compiler.Event) -> Void in })
            switch result {
            case .success: accepted += 1
            case .failure(let rejection): rejections[rejection.reason, default: 0] += 1
            }
        }
        print(Self.probeLine(band: range.band, attempts: range.attempts, accepted: accepted, rejections: rejections))
        for reason in rejections.keys.sorted() {
            #expect(Self.reasons.contains(reason), "\(range): \(reason) is not a reason of the contract")
        }
        #expect(accepted == range.accepted, "\(range)")
        #expect(rejections == range.rejections, "\(range)")
    }

    @Test func probeLinesHaveEveryPromisedField() {
        let first: ProbeRange = ProbeRange.ci[3]
        let probe: String = Self.probeLine(band: first.band, attempts: first.attempts, accepted: first.accepted,
                                           rejections: first.rejections)
        #expect(probe == "PROBE geode band=3 range=0…99 accepted=6 ambiguous=46 invalidLevel=1 outOfBand=33 shape=14")
        #expect(Self.fields(probe) == ["band", "range", "accepted", "ambiguous", "invalidLevel", "outOfBand", "shape"])
        let slot: String = Self.slotLine(band: 4, slot: 16, attempt: 416, time: .milliseconds(1_250))
        #expect(slot == "PROBE geode slot band=4 slot=16 attempt=416 seconds=1.25")
        let compile: String = Self.compileLine(band: 0, report: BandReport())
        #expect(compile.hasPrefix("PROBE geode compile "))
        #expect(Self.fields(compile) == ["band", "attempts", "solves", "work", "exits", "agree", "seconds"])
    }

    @Test func probeRangesCoverEveryAttemptOnce() {
        #expect(ProbeRange.ci.count == Manifest.bandCount)
        #expect(ProbeRange.full.count == 10)
        for (table, attempts) in [(ProbeRange.ci, 100), (ProbeRange.full, 1_000)] {
            var next: [Int] = [0, 0, 0, 0, 0]
            for range in table {
                #expect(range.attempts.lowerBound == next[range.band], "\(range): a gap or an overlap")
                next[range.band] = range.attempts.upperBound + 1
                var counted: Int = range.accepted
                for count in range.rejections.values { counted += count }
                #expect(counted == range.attempts.count, "\(range): the model's counts add up")
            }
            #expect(next == [attempts, attempts, attempts, attempts, attempts])
        }
    }

    // MARK: Tool tests

    /// The standard catalog compiled whole, with the figures of every band; `printsSlots` prints each filled slot.
    static func compileCatalog(printsSlots: Bool) throws -> (catalog: AuroraGeodeCurriculum, reports: [BandReport]) {
        var reports: [BandReport] = []
        var current: BandReport = BandReport()
        var bandStart: ContinuousClock.Instant = ContinuousClock.now
        var slotStart: ContinuousClock.Instant = bandStart
        let catalog: AuroraGeodeCurriculum = try Compiler.compile(
            Manifest.standard,
            observe: { (event: Compiler.Event) -> Void in
                switch event {
                case let .counted(_, exits):
                    current.exits += exits
                case .solved(let record):
                    current.solves += 1
                    current.work += record.work
                    if record.agrees { current.agree += 1 }
                case let .filled(band, slot, attempt):
                    let now: ContinuousClock.Instant = ContinuousClock.now
                    if slot >= Manifest.authoredPerBand { current.attempts += attempt + 1 }
                    if printsSlots { print(slotLine(band: band, slot: slot, attempt: attempt, time: now - slotStart)) }
                    slotStart = now
                case .compiled(let band, _):
                    let now: ContinuousClock.Instant = ContinuousClock.now
                    current.time = now - bandStart
                    print(compileLine(band: band, report: current))
                    reports.append(current)
                    current = BandReport()
                    bandStart = now
                    slotStart = now
                }
            })
        return (catalog: catalog, reports: reports)
    }

    /// `Core/Resources/<resourceName>.json` beside this test directory.
    static func resourceURL() -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core").appendingPathComponent("Resources")
            .appendingPathComponent(AuroraGeodeCurriculum.resourceName + ".json")
    }

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        let made: (catalog: AuroraGeodeCurriculum, reports: [BandReport]) = try Self.compileCatalog(printsSlots: true)
        let digest: String = made.catalog.digest
        let isEqual: Bool = digest == AuroraGeodeCurriculumTests.modelCatalogDigest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(isEqual ? "equal" : "differ")")
        let data: Data = made.catalog.encoded()
        print("PROBE curriculum-bytes \(data.count)")
        #expect(made.catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        #expect(made.reports.count == Manifest.bandCount)
        for report in made.reports { #expect(report.agree == report.solves) }
        try data.write(to: Self.resourceURL())
    }

    @Test func compileTimeOfTheCatalog() throws {
        guard Self.isFull else { return }
        let made: (catalog: AuroraGeodeCurriculum, reports: [BandReport]) = try Self.compileCatalog(printsSlots: false)
        #expect(made.catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        #expect(made.reports.count == Manifest.bandCount)
    }
}
