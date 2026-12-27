// GeodeLocksmithProbeTests — feature R03-G25-03 T-R03G2503-027, -028, -041 (agent B) (FR-R03G2503-004, -009, -010;
// SC-R03G2503-007; research D8; plan §Probe lines). No test here reads the stored catalog, so the suite runs on the
// `{}` bootstrap. Bands count from 0 here (the spec's band 1 is band index 0).
//
// `probe(range:)` draws attempt k of band index b from `SeededRandom(seed: derive(0x2503 ^ (b + 1), index: k))` through
// the compiler's own `candidate` with an empty seen set:
//
// - CI mode (default): attempts 0 … 99 of band indices 0 … 2 and 0 … 39 of 3 and 4. Attempts equal accepted plus
//   rejections and every reason is one a drawn attempt can have. The counts are printed, not compared.
// - Full mode (`VC_PROBE_FULL=1`): attempts 0 … 999 of every band. The same checks, and every count equals the lead's
//   independent Python model (`g2503`, prediction digest e4c1ebf5…).
//
// Every case prints one line (seconds are printed, never asserted):
//
//   PROBE band <b> mode ci|full attempts <a> accepted <n> rejections <reason>=<count>… seconds <t>
//
// `writeCurriculum` returns at once without `VC_WRITE_CURRICULUM=1`. With it (the only way the stored resource is made,
// and the one case exempt from the 10 s rule) it compiles the standard manifest once, prints the bands, the digest
// beside the model's and the byte count, and writes the canonical bytes to `Core/Resources`, found from `#filePath` and
// never printed. `probeCompileTimeOfTheCatalog` compiles the catalog in a release build only.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import GeodeLocksmithCore

/// One probe case: a band index, its attempts 0 … `attempts` − 1 and, in full mode, the model's counts.
struct ProbeRange: Sendable, Equatable, CustomTestStringConvertible {
    /// The band index, 0 … 4.
    let band: Int
    /// CI mode 100, 100, 100, 40, 40; full mode 1,000 each.
    let attempts: Int
    /// "accepted" and every rejection count; nil in CI mode.
    let expected: [String: Int]?

    var testDescription: String { "band \(band) attempts 0…\(attempts - 1)" }
}

@Suite struct GeodeLocksmithProbeTests {
    typealias Compiler = GeodeLocksmithCompiler
    typealias Manifest = GeodeLocksmithCurriculumManifest
    typealias Shape = GeodeLocksmithBandShape
    typealias Failure = GeodeLocksmithCurriculumError

    /// True under `VC_PROBE_FULL=1`.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// The reasons a drawn attempt with an empty seen set can have. Not among them: `trivial`, `undecided`,
    /// `uncertified` and `noContrast`, which cannot occur (GeodeLocksmithCompilerTests states why); `duplicate`, which
    /// needs a seen set; and `unsolvable`, `targetFails`, `outOfBand`, `overBudget` and `unverified`, which the draft,
    /// the counter and the start draw exclude and only constructed levels reach.
    static let drawnReasons: Set<String> = ["invalidLevel", "ambiguous", "noStart", "untaught"]

    /// The attempts per band of the CI mode.
    static let ciAttempts: [Int] = [100, 100, 100, 40, 40]

    /// MODEL: the counts of attempts 0 … 999 per band (out.txt §grounding).
    static let fullRows: [[String: Int]] = [
        ["accepted": 304, "ambiguous": 586, "untaught": 110],
        ["accepted": 433, "ambiguous": 411, "noStart": 1, "untaught": 155],
        ["accepted": 665, "ambiguous": 279, "invalidLevel": 35, "noStart": 5, "untaught": 16],
        ["accepted": 608, "ambiguous": 362, "invalidLevel": 5, "untaught": 25],
        ["accepted": 880, "ambiguous": 96, "invalidLevel": 2, "noStart": 22],
    ]

    /// MODEL: the catalog digest (a labelled model constant, never a pin).
    static let modelDigest: String = "e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4"

    /// MODEL: the generated attempts and rejections of the catalog per band (out.txt §catalog).
    static let modelCompile: [String] = [
        "attempts 50 rejections ambiguous=25 untaught=7",
        "attempts 45 rejections ambiguous=17 untaught=10",
        "attempts 24 rejections ambiguous=5 untaught=1",
        "attempts 25 rejections ambiguous=7",
        "attempts 20 rejections ambiguous=1 noStart=1",
    ]

    /// The cases of the mode in force, one per band.
    static let ranges: [ProbeRange] = {
        var list: [ProbeRange] = []
        for band in 0..<fullRows.count {
            list.append(ProbeRange(band: band, attempts: isFull ? 1_000 : ciAttempts[band],
                                   expected: isFull ? fullRows[band] : nil))
        }
        return list
    }()

    // MARK: Helpers

    /// Seconds with `digits` decimals.
    static func seconds(_ duration: Duration, digits: Int = 2) -> String {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return String(format: "%.\(digits)f", Double(parts.seconds) + Double(parts.attoseconds) / 1e18)
    }

    /// "key=count" pairs, keys ascending; "none" when empty.
    static func pairs(_ counts: [String: Int]) -> String {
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

    /// The `PROBE band` line of `counts` ("accepted" and the rejections).
    static func line(band: Int, mode: String, attempts: Int, counts: [String: Int], time: Duration) -> String {
        var rejections: [String: Int] = counts
        rejections["accepted"] = nil
        return "PROBE band \(band) mode \(mode) attempts \(attempts) accepted \(counts["accepted"] ?? 0)"
            + " rejections \(pairs(rejections)) seconds \(seconds(time))"
    }

    /// The generated attempts and rejections of one compiled band, as ``modelCompile`` writes them.
    static func compileCounts(_ rejections: [String: Int]) -> String {
        let attempts: Int = Manifest.perBand - Manifest.authoredPerBand + total(rejections)
        return "attempts \(attempts) rejections \(pairs(rejections))"
    }

    /// The stored resource beside this test folder: `Core/Resources/GeodeLocksmithCurriculum.json`.
    static func resourceURL() -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core").appendingPathComponent("Resources")
            .appendingPathComponent(GeodeLocksmithCurriculum.resourceName + ".json")
    }

    /// `base` with another attempt bound.
    static func bounded(_ base: Shape, attempts: Int) -> Shape {
        Shape(name: base.name, rings: base.rings, crystals: base.crystals, offset: base.offset,
              prelocked: base.prelocked, mostLocked: base.mostLocked, halfNormal: base.halfNormal,
              halfOffset: base.halfOffset, halfTurn: base.halfTurn, moves: base.moves, slack: base.slack,
              attempts: attempts, ideas: base.ideas)
    }

    // MARK: T-027 — the probe

    @Test(arguments: GeodeLocksmithProbeTests.ranges) func probe(range: ProbeRange) {
        let shape: Shape = Manifest.standard.shapes[range.band]
        var counts: [String: Int] = ["accepted": 0]
        let begin: ContinuousClock.Instant = ContinuousClock.now
        for attempt in 0..<range.attempts {
            let seed: UInt64 = SeedDerivation.derive(0x2503 ^ UInt64(range.band + 1), index: UInt64(attempt))
            var random: SeededRandom = SeededRandom(seed: seed)
            let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: range.band, random: &random, seen: [])
            switch result {
            case .failure(let rejection):
                counts[rejection.reason, default: 0] += 1
                #expect(Self.drawnReasons.contains(rejection.reason), "attempt \(attempt): \(rejection.reason)")
            case .success(let found):
                counts["accepted", default: 0] += 1
                let made: Compiler.Accepted = found.value
                #expect(made.witness.solutionCount == 1, "attempt \(attempt)")
                #expect(shape.moves.contains(made.witness.moveCount), "attempt \(attempt)")
                #expect(made.level.locked.count == made.repairs, "attempt \(attempt)")
                #expect(made.repairs <= shape.mostLocked, "attempt \(attempt)")
            }
        }
        print(Self.line(band: range.band, mode: Self.isFull ? "full" : "ci", attempts: range.attempts, counts: counts,
                        time: ContinuousClock.now - begin))
        #expect(Self.total(counts) == range.attempts)
        if let expected = range.expected { #expect(counts == expected, "band \(range.band) against the model") }
    }

    @Test func probeRowsCoverEveryBandAndAddUp() {
        #expect(Self.ranges.count == Manifest.bandCount)
        #expect(Self.ciAttempts.count == Manifest.bandCount)
        for band in 0..<Self.fullRows.count {
            #expect(Self.total(Self.fullRows[band]) == 1_000, "band \(band)")
            #expect(Self.ranges[band].band == band)
        }
        let line: String = Self.line(band: 3, mode: "ci", attempts: 3, counts: ["accepted": 1, "noStart": 2],
                                     time: .zero)
        #expect(line == "PROBE band 3 mode ci attempts 3 accepted 1 rejections noStart=2 seconds 0.00")
        #expect(Self.compileCounts(["ambiguous": 25, "untaught": 7]) == Self.modelCompile[0])
    }

    // MARK: T-028 — the write path and the compile time

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        var bands: Int = 0
        var last: ContinuousClock.Instant = ContinuousClock.now
        let begin: ContinuousClock.Instant = last
        let catalog: GeodeLocksmithCurriculum = try Compiler.compile(
            Manifest.standard, onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                let counts: String = Self.compileCounts(rejections)
                print("PROBE compile band \(band) seconds \(Self.seconds(now - last)) \(counts)"
                      + " model \(counts == Self.modelCompile[band] ? "equal" : "differ")")
                last = now
                bands += 1
            })
        print("PROBE compile seconds \(Self.seconds(ContinuousClock.now - begin)) entries \(catalog.entries.count)")
        try #require(bands == Manifest.bandCount)
        try #require(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        print("PROBE curriculum-digest \(catalog.digest)")
        print("PROBE curriculum-model-digest \(catalog.digest == Self.modelDigest ? "equal" : "differ")")
        let data: Data = catalog.encoded()
        print("PROBE resource-bytes \(data.count)")
        try data.write(to: Self.resourceURL())
    }

    @Test func probeCompileTimeOfTheCatalog() throws {
        #if DEBUG
        print("PROBE compile-time is a release probe")
        #else
        let begin: ContinuousClock.Instant = ContinuousClock.now
        let catalog: GeodeLocksmithCurriculum = try Compiler.compile(Manifest.standard)
        let time: Duration = ContinuousClock.now - begin
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        print("PROBE compile-time seconds \(Self.seconds(time))")
        #endif
    }

    // MARK: T-041 — a band that cannot be filled

    @Test func unfillableBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [Shape] = standard.shapes
        shapes[0] = Self.bounded(shapes[0], attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        var catalog: GeodeLocksmithCurriculum?
        var refusal: Failure?
        do {
            catalog = try Compiler.compile(manifest)
        } catch {
            refusal = error
        }
        #expect(catalog == nil)
        #expect(refusal == .exhausted(band: 0, level: 2, rejections: ["ambiguous": 1]))
        #expect(refusal?.reasonCode == "r3-g25.curriculum")
    }
}
