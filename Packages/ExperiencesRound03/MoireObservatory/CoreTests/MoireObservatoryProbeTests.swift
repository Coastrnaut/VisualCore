// MoireObservatoryProbeTests — feature R03-G22-03 T-R03G2203-019, -020 (FR-R03G2203-004, -009, -010; plan §Probe
// lines; research D8). Neither mode of the probe reads the stored catalog.
//
// `probe(range:)` draws attempt k of band index b from `SeededRandom(seed: derive(0x2203 ^ (b + 1), index: k))` through
// the compiler's own `candidate` with an empty seen set, and asserts the counts of the lead's Python model:
//
// - CI mode (default): attempts 0 … 99, one case per band.
// - Full mode (`VC_PROBE_FULL=1`, the `probe-full` check): attempts 0 … 999, one case per band.
//
// Every case prints one line (seconds are printed, never asserted):
//
//   PROBE band <b> mode ci|full part <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>…
//   moves <m>=<count>… rounds <r>=<count>… locks <l>=<count>… seconds <t>
//
// `writeCurriculum` returns at once without `VC_WRITE_CURRICULUM=1`. With it (the `resource-write` check, the only way
// the stored resource is made) it compiles the standard manifest once, prints the bands, the digest beside the model's,
// one line per entry and the byte count, and writes the canonical bytes to `Core/Resources` (found from `#filePath`,
// never printed).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// The counts of one probe case, as texts of ascending "key=count" pairs ("none" when empty).
struct MoireProbeRow: Sendable, Equatable {
    let accepted: Int
    let rejections: String
    let moves: String
    let rounds: String
    let locks: String
}

/// One probe case: a band index, its first attempts and the model's counts.
struct MoireProbeRange: Sendable, CustomTestStringConvertible {
    let band: Int
    let attempts: Int
    let model: MoireProbeRow

    var testDescription: String { "band \(band) attempts 0…\(attempts - 1)" }
}

@Suite struct MoireObservatoryProbeTests {
    typealias Compiler = MoireObservatoryCompiler
    typealias Manifest = MoireObservatoryCurriculumManifest
    typealias Shape = MoireObservatoryBandShape

    /// True under `VC_PROBE_FULL=1`.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// True under `VC_WRITE_CURRICULUM=1`.
    static let isWrite: Bool = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"] == "1"

    /// The reasons a generated candidate may be refused with (contract; `duplicate` needs a seen set).
    static let namedReasons: Set<String> = ["strays", "sparse", "ambiguous", "outOfBand", "untaught"]

    /// The model's counts of attempts 0 … 99 (contract §Fixtures).
    static let ciRows: [MoireProbeRow] = [
        MoireProbeRow(accepted: 27, rejections: "ambiguous=45 strays=28", moves: "1=5 2=22", rounds: "0=27",
                      locks: "0=27"),
        MoireProbeRow(accepted: 14, rejections: "ambiguous=69 strays=17", moves: "2=4 3=10", rounds: "0=14",
                      locks: "0=14"),
        MoireProbeRow(accepted: 12, rejections: "ambiguous=68 sparse=12 strays=8", moves: "4=12", rounds: "0=12",
                      locks: "1=12"),
        MoireProbeRow(accepted: 9, rejections: "ambiguous=51 outOfBand=10 sparse=21 strays=9", moves: "5=9",
                      rounds: "0=7 1=2", locks: "0=9"),
        MoireProbeRow(accepted: 3, rejections: "ambiguous=52 sparse=45", moves: "6=3", rounds: "0=3", locks: "1=3"),
    ]

    /// The model's counts of attempts 0 … 999 (research D8).
    static let fullRows: [MoireProbeRow] = [
        MoireProbeRow(accepted: 275, rejections: "ambiguous=462 strays=263", moves: "1=64 2=211", rounds: "0=275",
                      locks: "0=275"),
        MoireProbeRow(accepted: 164, rejections: "ambiguous=678 strays=158", moves: "2=43 3=121", rounds: "0=164",
                      locks: "0=164"),
        MoireProbeRow(accepted: 146, rejections: "ambiguous=654 sparse=142 strays=58", moves: "4=146",
                      rounds: "0=138 1=8", locks: "1=146"),
        MoireProbeRow(accepted: 75, rejections: "ambiguous=542 outOfBand=105 sparse=133 strays=145", moves: "5=75",
                      rounds: "0=64 1=11", locks: "0=75"),
        MoireProbeRow(accepted: 38, rejections: "ambiguous=496 outOfBand=3 sparse=463", moves: "6=38",
                      rounds: "0=36 1=2", locks: "1=38"),
    ]

    /// The model's catalog compile per band (out.txt §catalog).
    static let modelCompile: [String] = [
        "attempts 65 rejections ambiguous=23 duplicate=4 strays=20",
        "attempts 117 rejections ambiguous=75 strays=24",
        "attempts 131 rejections ambiguous=86 sparse=16 strays=11",
        "attempts 138 rejections ambiguous=66 outOfBand=19 sparse=17 strays=18",
        "attempts 585 rejections ambiguous=279 outOfBand=3 sparse=283 strays=2",
    ]

    /// The fields every `PROBE band` line carries, in order (plan §Probe lines).
    static let probeFields: [String] = ["PROBE band ", " mode ", " part ", " attempts ", " accepted ", " rejections ",
                                        " moves ", " rounds ", " locks ", " seconds "]

    /// The fields every `PROBE compile` line carries, in order.
    static let compileFields: [String] = ["PROBE compile band ", " seconds ", " attempts ", " rejections "]

    /// The cases of the mode in force, one per band.
    static let ranges: [MoireProbeRange] = {
        let rows: [MoireProbeRow] = isFull ? fullRows : ciRows
        var list: [MoireProbeRange] = []
        for band in 0..<rows.count {
            list.append(MoireProbeRange(band: band, attempts: isFull ? 1_000 : 100, model: rows[band]))
        }
        return list
    }()

    /// Seconds with two decimals.
    static func seconds(_ duration: Duration) -> String {
        let parts: (seconds: Int64, attoseconds: Int64) = duration.components
        return String(format: "%.2f", Double(parts.seconds) + Double(parts.attoseconds) / 1e18)
    }

    /// "key=count" pairs, keys ascending; "none" when empty.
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

    /// The counts of `row` as printed after the attempts.
    static func text(_ row: MoireProbeRow) -> String {
        "accepted \(row.accepted) rejections \(row.rejections) moves \(row.moves) rounds \(row.rounds)"
            + " locks \(row.locks)"
    }

    /// The `PROBE band` line.
    static func line(band: Int, mode: String, attempts: Int, row: MoireProbeRow, time: Duration) -> String {
        "PROBE band \(band) mode \(mode) part 0…\(attempts - 1) attempts \(attempts) \(text(row))"
            + " seconds \(seconds(time))"
    }

    /// The `PROBE compile` line of one band.
    static func compileLine(band: Int, time: Duration, rejections: [String: Int]) -> String {
        let attempts: Int = Manifest.perBand - Manifest.authoredPerBand + total(rejections)
        return "PROBE compile band \(band) seconds \(seconds(time)) attempts \(attempts)"
            + " rejections \(pairs(rejections))"
    }

    @Test(arguments: MoireObservatoryProbeTests.ranges) func probe(range: MoireProbeRange) {
        let shape: Shape = Manifest.standard.shapes[range.band]
        var rejections: [String: Int] = [:]
        var moves: [Int: Int] = [:]
        var rounds: [Int: Int] = [:]
        var locks: [Int: Int] = [:]
        var accepted: Int = 0
        let clock: ContinuousClock.Instant = ContinuousClock.now
        for attempt in 0..<range.attempts {
            let seed: UInt64 = SeedDerivation.derive(0x2203 ^ UInt64(range.band + 1), index: UInt64(attempt))
            var random: SeededRandom = SeededRandom(seed: seed)
            let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
                Compiler.candidate(shape, band: range.band, random: &random, seen: [])
            switch result {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
                #expect(Self.namedReasons.contains(rejection.reason), "attempt \(attempt): \(rejection.reason)")
            case .success(let found):
                accepted += 1
                let made: Compiler.Accepted = found.value
                moves[made.witness.moveCount, default: 0] += 1
                rounds[made.repairs, default: 0] += 1
                locks[made.level.locked.count, default: 0] += 1
                #expect(found.order == made.witness.moveCount, "attempt \(attempt)")
                #expect(made.witness.solutionCount == 1, "attempt \(attempt)")
                #expect(found.key == Compiler.geometryKey(made.level), "attempt \(attempt)")
            }
        }
        let row: MoireProbeRow = MoireProbeRow(accepted: accepted, rejections: Self.pairs(rejections),
                                               moves: Self.pairs(moves), rounds: Self.pairs(rounds),
                                               locks: Self.pairs(locks))
        print(Self.line(band: range.band, mode: Self.isFull ? "full" : "ci", attempts: range.attempts, row: row,
                        time: ContinuousClock.now - clock))
        if Self.isFull { print("PROBE band \(range.band) model \(Self.text(range.model))") }
        #expect(accepted + Self.total(rejections) == range.attempts)
        #expect(row == range.model)
    }

    @Test func probeLinesListEveryPromisedField() {
        let empty: MoireProbeRow = MoireProbeRow(accepted: 0, rejections: Self.pairs([String: Int]()),
                                                 moves: "none", rounds: "none", locks: "none")
        var lines: [(text: String, fields: [String])] = []
        for mode in ["ci", "full"] {
            lines.append((Self.line(band: 0, mode: mode, attempts: 100, row: empty, time: .zero), Self.probeFields))
        }
        lines.append((Self.compileLine(band: 0, time: .zero, rejections: [:]), Self.compileFields))
        for item in lines {
            var from: String.Index = item.text.startIndex
            for field in item.fields {
                let found: Range<String.Index>? = item.text.range(of: field, range: from..<item.text.endIndex)
                #expect(found != nil, "\"\(field)\" is missing or out of order in \(item.text)")
                // The blank that ends one field may begin the next.
                if let found { from = item.text.index(before: found.upperBound) }
            }
        }
        #expect(Self.compileLine(band: 1, time: .milliseconds(1_250), rejections: ["strays": 2, "ambiguous": 3])
                == "PROBE compile band 1 seconds 1.25 attempts 23 rejections ambiguous=3 strays=2")
    }

    @Test func writeCurriculum() throws {
        guard Self.isWrite else { return }
        var clock: ContinuousClock.Instant = ContinuousClock.now
        var lines: [String] = []
        let fresh: MoireObservatoryCurriculum = try Compiler.compile(
            Manifest.standard,
            onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                lines.append(Self.compileLine(band: band, time: now - clock, rejections: rejections)
                             + " model \(Self.modelCompile[band])")
                clock = now
            })
        for line in lines { print(line) }
        #expect(lines.count == Manifest.bandCount)
        #expect(fresh.entries.count == Manifest.bandCount * Manifest.perBand)
        let model: String = MoireObservatoryCurriculumTests.modelDigest
        print("PROBE curriculum-digest \(fresh.digest)")
        print("PROBE curriculum-model-digest \(fresh.digest == model ? "equal" : "differ")")
        for entry in fresh.entries {
            print("PROBE curriculum-line \(entry.index) \(MoireObservatoryCurriculum.digestLine(entry))")
        }
        let data: Data = fresh.encoded()
        let resource: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core/Resources/\(MoireObservatoryCurriculum.resourceName).json")
        try data.write(to: resource, options: .atomic)
        print("PROBE resource-bytes \(data.count)")
    }
}
