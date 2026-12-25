// InterferenceOrchardProbeTests — feature R03-G15-03 (task T-R03G1503-008; research §Tuning). Runs the compiler's
// own candidate step (generate, repair through the screen, start, build, accept, the move-count and idea checks) on
// each standard band shape until 20 candidates are accepted or the shape's attempts are spent, and prints one
// `PROBE <band> …` line per band with the attempts, the acceptances, the rejections by reason, the repair rounds, the
// move range and median, the median and largest search work, the largest certificate and the seconds spent, so the
// Swift figures can be set beside the planning model's. It asserts only that every band accepts at least one
// candidate; the figures are read from the log (no wall-clock assertion). Duplicates are not counted (empty `seen`).
//
// With `VC_WRITE_CURRICULUM` set ("1" names the module resource, any other value is an output path) the full standard
// catalog is compiled once (`InterferenceOrchardCompiler.compile`), its seconds printed, and its canonical bytes
// written; this is the only way the stored resource is made. Without the switch that test does nothing.

import Foundation
import Testing
import VisualCoreSimulation
@testable import InterferenceOrchardCore

@Suite struct InterferenceOrchardProbeTests {
    /// The acceptances wanted per band before the probe stops.
    static let wanted: Int = 20

    /// The output path of the write switch, or nil ("1" names the module resource).
    static let writePath: String? = {
        guard let value = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !value.isEmpty else {
            return nil
        }
        if value != "1" { return value }
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(InterferenceOrchardCurriculum.resourceName + ".json")
        return resource.path
    }()

    /// The median of `values` (0 for none).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// Seconds since `start` with two decimals.
    static func seconds(since start: ContinuousClock.Instant) -> String {
        let elapsed: Duration = ContinuousClock.now - start
        let value: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        return String(format: "%.2f", value)
    }

    @Test(arguments: 0..<5)
    func probe(band: Int) {
        let manifest: OrchardCurriculumManifest = OrchardCurriculumManifest.standard
        let shape: OrchardBandShape = manifest.shapes[band]
        var random: SeededRandom = SeededRandom(seed: manifest.seed ^ (0x9E37_79B9_7F4A_7C15 &* UInt64(band + 1)))
        var attempts: Int = 0
        var rejections: [String: Int] = [:]
        var works: [Int] = []
        var moves: [Int] = []
        var repairs: [Int] = []
        var largestCertificate: Int = 0
        let start: ContinuousClock.Instant = ContinuousClock.now
        while works.count < Self.wanted && attempts < shape.attempts {
            attempts += 1
            switch InterferenceOrchardCompiler.candidate(shape, band: band, random: &random, seen: []) {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                let witness: OrchardWitness = found.value.witness
                works.append(witness.work)
                moves.append(witness.moves.count)
                repairs.append(found.value.repairs)
                largestCertificate = max(largestCertificate, witness.certificate?.entries.count ?? 0)
            }
        }
        var reasons: [String] = []
        for reason in rejections.keys.sorted() { reasons.append("\(reason)=\(rejections[reason] ?? 0)") }
        print("PROBE \(shape.name) attempts=\(attempts) accepted=\(works.count)"
              + " rejected=[\(reasons.joined(separator: ","))]"
              + " moves=\(moves.min() ?? 0)-\(moves.max() ?? 0) movesMedian=\(Self.median(moves))"
              + " repairsMedian=\(Self.median(repairs)) repairsMax=\(repairs.max() ?? 0)"
              + " workMedian=\(Self.median(works)) workMax=\(works.max() ?? 0)"
              + " certificateMax=\(largestCertificate) seconds=\(Self.seconds(since: start))")
        #expect(!works.isEmpty)
    }

    @Test func writeCurriculum() throws {
        guard let path = Self.writePath else { return }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let fresh: InterferenceOrchardCurriculum = try InterferenceOrchardCompiler.compile(
            OrchardCurriculumManifest.standard)
        print("PROBE compile seconds=\(Self.seconds(since: start)) entries=\(fresh.entries.count)"
              + " digest=\(fresh.digest)")
        try fresh.encoded().write(to: URL(fileURLWithPath: path))
    }
}
