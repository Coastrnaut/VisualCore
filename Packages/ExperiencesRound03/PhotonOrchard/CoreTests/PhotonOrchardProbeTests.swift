// PhotonOrchardProbeTests — feature R03-G17-03 (task T-R03G1703-012; research §Tuning), modelled on Color Vaults' and
// Interference Orchard's probes. Runs the compiler's own candidate step (generate, twin, screen, repair, start,
// build, accept, the move-count and idea checks) on each standard band shape until 20 candidates are accepted or the
// shape's attempts are spent, and prints one `PROBE <band> …` line per band with the attempts, the acceptances, the
// rejections by reason, the repair rounds, the move range and median, the median and largest search work, the largest
// certificate and the seconds spent, so the Swift figures can be set beside the planning model's. Each band also
// drafts 20 recipes from its own seed and checks every beam's walk against `PhotonOrchardField.trace` and the plain
// trace (`PhotonOrchardCompilerTests.confirmWalk`). It asserts only that every band accepts at least one candidate
// and that the walks agree; the figures are read from the log (no wall-clock assertion). Duplicates are not counted
// (empty `seen`).
//
// With `VC_WRITE_CURRICULUM` set ("1" names the module resource, any other value is an output path) the full standard
// catalog is compiled once (`PhotonOrchardCompiler.compile`), its seconds printed, and its canonical bytes written;
// this is the only way the stored resource is made. Without the switch that test does nothing.

import Foundation
import Testing
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardProbeTests {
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
            .appendingPathComponent(PhotonOrchardCurriculum.resourceName + ".json")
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
    func probe(band: Int) throws {
        let manifest: PhotonCurriculumManifest = PhotonCurriculumManifest.standard
        let shape: PhotonBandShape = manifest.shapes[band]
        var random: SeededRandom = SeededRandom(seed: manifest.seed ^ (0x9E37_79B9_7F4A_7C15 &* UInt64(band + 1)))
        var attempts: Int = 0
        var rejections: [String: Int] = [:]
        var works: [Int] = []
        var moves: [Int] = []
        var repairs: [Int] = []
        var leaves: [Int] = []
        var largestCertificate: Int = 0
        let start: ContinuousClock.Instant = ContinuousClock.now
        while works.count < Self.wanted && attempts < shape.attempts {
            attempts += 1
            switch PhotonOrchardCompiler.candidate(shape, band: band, random: &random, seen: []) {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                let witness: PhotonWitness = found.value.witness
                works.append(witness.work)
                moves.append(witness.moveCount)
                repairs.append(found.value.repairs)
                leaves.append(found.value.recipe.leafCells.count)
                largestCertificate = max(largestCertificate, witness.certificate?.entries.count ?? 0)
            }
        }
        let searchSeconds: String = Self.seconds(since: start)
        var walkRandom: SeededRandom = SeededRandom(seed: manifest.seed ^ (0xC2B2_AE3D_27D4_EB4F &* UInt64(band + 1)))
        var walked: Int = 0
        for _ in 0..<20 {
            if case .success(let draft) = PhotonOrchardCompiler.draft(shape, random: &walkRandom) {
                walked += 1
                try PhotonOrchardCompilerTests.confirmWalk(draft)
            }
        }
        var reasons: [String] = []
        for reason in rejections.keys.sorted() { reasons.append("\(reason)=\(rejections[reason] ?? 0)") }
        print("PROBE \(shape.name) attempts=\(attempts) accepted=\(works.count)"
              + " rejected=[\(reasons.joined(separator: ","))]"
              + " moves=\(moves.min() ?? 0)-\(moves.max() ?? 0) movesMedian=\(Self.median(moves))"
              + " repairsMedian=\(Self.median(repairs)) repairsMax=\(repairs.max() ?? 0)"
              + " leavesMax=\(leaves.max() ?? 0)"
              + " workMedian=\(Self.median(works)) workMax=\(works.max() ?? 0)"
              + " certificateMax=\(largestCertificate) seconds=\(searchSeconds) walkChecked=\(walked)")
        #expect(!works.isEmpty)
    }

    @Test func writeCurriculum() throws {
        guard let path = Self.writePath else { return }
        let start: ContinuousClock.Instant = ContinuousClock.now
        let fresh: PhotonOrchardCurriculum = try PhotonOrchardCompiler.compile(PhotonCurriculumManifest.standard)
        print("PROBE compile seconds=\(Self.seconds(since: start)) entries=\(fresh.entries.count)"
              + " digest=\(fresh.digest)")
        try fresh.encoded().write(to: URL(fileURLWithPath: path))
    }
}
