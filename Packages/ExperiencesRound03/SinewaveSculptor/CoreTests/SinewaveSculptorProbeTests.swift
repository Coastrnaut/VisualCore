// SinewaveSculptorProbeTests — feature R03-G11-03 (task T-R03G1103-012; research D8). Runs the compiler's own
// candidate step (generate, repair, accept, idea check) on each standard band shape until 30 candidates are accepted
// or the shape's attempts are spent, and prints one `PROBE <band> …` line per band with the attempts, the
// acceptances, the rejections by reason, the median and largest solver work, the largest certificate, the largest
// setting space, the move range and median, the most voids and the number of accepted levels with a void, so the
// Swift figures can be set beside the planning model's. It asserts only that every band accepts at least one
// candidate; the figures are read from the log (no wall-clock assertion). Duplicates are not counted (empty `seen`).

import Testing
import VisualCoreSimulation
@testable import SinewaveSculptorCore

@Suite struct SinewaveSculptorProbeTests {
    /// The acceptances wanted per band before the probe stops.
    static let wanted: Int = 30

    /// The median of `values` (0 for none).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    @Test(arguments: 0..<5)
    func probe(band: Int) {
        let manifest: SculptorCurriculumManifest = SculptorCurriculumManifest.standard
        let shape: SculptorBandShape = manifest.shapes[band]
        var random: SeededRandom = SeededRandom(seed: manifest.seed ^ (0x9E37_79B9_7F4A_7C15 &* UInt64(band + 1)))
        var attempts: Int = 0
        var rejections: [String: Int] = [:]
        var works: [Int] = []
        var moves: [Int] = []
        var largestCertificate: Int = 0
        var largestSpace: Int = 0
        var mostVoids: Int = 0
        var withVoids: Int = 0
        while works.count < Self.wanted && attempts < shape.attempts {
            attempts += 1
            switch SinewaveSculptorCompiler.candidate(shape, band: band, random: &random, seen: []) {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                let witness: SculptorWitness = found.value.witness
                works.append(witness.work)
                moves.append(witness.moveCount)
                largestCertificate = max(largestCertificate, witness.certificate?.entries.count ?? 0)
                let voids: Int = found.value.recipe.voids.count
                mostVoids = max(mostVoids, voids)
                if voids > 0 { withVoids += 1 }
                if let level = try? SinewaveSculptorCompiler.level(from: found.value.recipe, id: "ss-probe",
                                                                   budget: 60) {
                    largestSpace = max(largestSpace, level.settingCount)
                }
            }
        }
        let reasons: String = rejections.keys.sorted().map { "\($0)=\(rejections[$0] ?? 0)" }.joined(separator: ",")
        print("PROBE \(shape.name) attempts=\(attempts) accepted=\(works.count) rejected=[\(reasons)]"
              + " workMedian=\(Self.median(works)) workMax=\(works.max() ?? 0) certificateMax=\(largestCertificate)"
              + " spaceMax=\(largestSpace) moves=\(moves.min() ?? 0)-\(moves.max() ?? 0)"
              + " movesMedian=\(Self.median(moves)) voidsMax=\(mostVoids) withVoids=\(withVoids)")
        #expect(!works.isEmpty)
    }
}
