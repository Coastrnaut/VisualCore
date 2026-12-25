// NeonMosaicRouteProbeTests — feature R03-G12-03 (task T-R03G1203-013; research D8). Runs the compiler's own
// candidate step (generate, repair, walk, accept, idea check) on each standard band shape until 30 candidates are
// accepted or the shape's attempts are spent, and prints one `PROBE <band> …` line per band with the attempts, the
// acceptances, the rejections by reason, the swap range and median, the median and largest search nodes, the largest
// discovered states and the largest certificate, so the Swift figures can be set beside the planning model's. It
// asserts only that every band accepts at least one candidate; the figures are read from the log (no wall-clock
// assertion). Duplicates are not counted (empty `seen`).

import Testing
import VisualCoreSimulation
@testable import NeonMosaicRouteCore

@Suite struct NeonMosaicRouteProbeTests {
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
        let manifest: MosaicCurriculumManifest = MosaicCurriculumManifest.standard
        let shape: MosaicBandShape = manifest.shapes[band]
        var random: SeededRandom = SeededRandom(seed: manifest.seed ^ (0x9E37_79B9_7F4A_7C15 &* UInt64(band + 1)))
        var attempts: Int = 0
        var rejections: [String: Int] = [:]
        var searches: [Int] = []
        var swaps: [Int] = []
        var largestStates: Int = 0
        var largestCertificate: Int = 0
        var mostPins: Int = 0
        while searches.count < Self.wanted && attempts < shape.attempts {
            attempts += 1
            switch NeonMosaicRouteCompiler.candidate(shape, band: band, random: &random, seen: []) {
            case .failure(let rejection):
                rejections[rejection.reason, default: 0] += 1
            case .success(let found):
                let witness: MosaicWitness = found.value.witness
                searches.append(witness.searchWork)
                swaps.append(witness.swapCount)
                largestStates = max(largestStates, witness.states)
                largestCertificate = max(largestCertificate, witness.certificate?.entries.count ?? 0)
                mostPins = max(mostPins, found.value.recipe.pinned.count)
            }
        }
        let reasons: String = rejections.keys.sorted().map { "\($0)=\(rejections[$0] ?? 0)" }.joined(separator: ",")
        print("PROBE \(shape.name) attempts=\(attempts) accepted=\(searches.count) rejected=[\(reasons)]"
              + " swaps=\(swaps.min() ?? 0)-\(swaps.max() ?? 0) swapsMedian=\(Self.median(swaps))"
              + " searchMedian=\(Self.median(searches)) searchMax=\(searches.max() ?? 0)"
              + " statesMax=\(largestStates) certificateMax=\(largestCertificate) pinsMax=\(mostPins)")
        #expect(!searches.isEmpty)
    }
}
