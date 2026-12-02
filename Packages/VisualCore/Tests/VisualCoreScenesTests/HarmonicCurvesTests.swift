// HarmonicCurvesTests — feature R03-F04 T-R03F04-008 (FR-R03F04-007, FR-R03F04-010; SC-R03F04-004; spec
// Clarification 5; research D5). R03-F03's fixed harmonic path (the same literal harmonics as HarmonicKernelTests)
// sampled at ticks 0 ..< 256 converts with scale 2.0 to world coordinates v / 2³⁰ × 2.0 exactly; the ribbon along it
// validates with no problems and keeps a committed digest; bad scales and a single sample are refused.
// Test data uses explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct HarmonicCurvesTests {
    /// The ribbon digest, recorded from the first host run on 2026-12-01; the same value must pass on the host, iOS 27.2
    /// and iOS 26.5 (SC-R03F04-004, SC-R03F04-006).
    static let goldenRibbonDigest: String = "210582b6a7c302f6f4a367cb59a1c868680c5020ac30d374f08d9dd19e50668d"

    private static let q30: Double = 1_073_741_824
    private static let scale: Double = 2.0
    private static let ticks: Range<Int64> = 0..<256

    /// The fixed 3-axis path of HarmonicKernelTests: explicit literal harmonics including the extremes.
    private static func fixedPath() throws -> HarmonicPath {
        var x: [Harmonic] = []
        x.append(Harmonic(amplitude: 20_000, frequency: 1, phase: 0))
        x.append(Harmonic(amplitude: 6_000, frequency: 3, phase: 16_384))
        x.append(Harmonic(amplitude: -1_500, frequency: 17, phase: 40_000))
        var y: [Harmonic] = []
        y.append(Harmonic(amplitude: 20_000, frequency: 2, phase: 8_192))
        y.append(Harmonic(amplitude: -5_000, frequency: 5, phase: 1_000))
        var z: [Harmonic] = []
        z.append(Harmonic(amplitude: 32_768, frequency: 1, phase: 49_152))
        z.append(Harmonic(amplitude: -32_768, frequency: 7, phase: 65_535))
        z.append(Harmonic(amplitude: 1, frequency: 1_024, phase: 12_345))
        return try HarmonicPath(x: x, y: y, z: z)
    }

    private static func fixedSamples() throws -> [HarmonicSample] {
        try fixedPath().samples(ticks: ticks)
    }

    /// The ribbon along the fixed curve: constant width 4.0 world units, one texture repeat over the whole length
    /// (so texture v stays within 0 … 1).
    private static func fixedRibbon() throws -> Mesh {
        let curve: CurveSamples = try HarmonicCurves.samples(try fixedSamples(), scale: scale, closed: false)
        return try Mesh.ribbon(curve, width: .constant(4.0), repeatLength: curve.length)
    }

    @Test func positionsAreExactlyScaledQ30Values() throws {
        let samples: [HarmonicSample] = try Self.fixedSamples()
        #expect(samples.count == 256)
        let curve: CurveSamples = try HarmonicCurves.samples(samples, scale: Self.scale, closed: false)
        // No two consecutive samples of this path coincide, so every sample is kept in order.
        #expect(curve.positions.count == samples.count)
        #expect(curve.isClosed == false)
        guard curve.positions.count == samples.count else { return }
        var mismatches: Int = 0
        for i in 0..<samples.count {
            let sample: HarmonicSample = samples[i]
            let p: Vec3 = curve.positions[i]
            let x: Double = Double(sample.x) / Self.q30 * 2.0
            let y: Double = Double(sample.y) / Self.q30 * 2.0
            let z: Double = Double(sample.z) / Self.q30 * 2.0
            if p.x != x || p.y != y || p.z != z { mismatches += 1 }
        }
        #expect(mismatches == 0)
    }

    @Test func ribbonValidatesWithNoProblems() throws {
        let ribbon: Mesh = try Self.fixedRibbon()
        #expect(ribbon.positions.count == 2 * 256)
        #expect(ribbon.indices.count == 6 * 255)
        let report: MeshReport = ribbon.validate()
        #expect(report.problems.isEmpty, "\(report)")
        #expect(report.moreProblems == 0)
    }

    @Test func ribbonDigestIsCommitted() throws {
        let digest: String = try Self.fixedRibbon().digest
        #expect(digest.count == 64)
        #expect(digest == Self.goldenRibbonDigest)
    }

    @Test func refusesBadScales() throws {
        let samples: [HarmonicSample] = try Self.fixedSamples()
        var scales: [Double] = []
        scales.append(0)
        scales.append(-1)
        scales.append(Double.nan)
        scales.append(Double.infinity)
        for scale in scales {
            #expect(throws: MeshError.self, "scale \(scale)") {
                _ = try HarmonicCurves.samples(samples, scale: scale, closed: false)
            }
            do {
                _ = try HarmonicCurves.samples(samples, scale: scale, closed: false)
                Issue.record("scale \(scale) was accepted")
            } catch {
                guard case .invalidInput(let text) = error else {
                    Issue.record("scale \(scale) gave \(error)")
                    continue
                }
                #expect(text.contains("scale"))
            }
        }
    }

    @Test func refusesASingleSample() throws {
        let samples: [HarmonicSample] = try Self.fixedSamples()
        var one: [HarmonicSample] = []
        one.append(samples[0])
        do {
            _ = try HarmonicCurves.samples(one, scale: Self.scale, closed: false)
            Issue.record("a single sample was accepted")
        } catch {
            guard case .invalidInput(let text) = error else { Issue.record("one sample gave \(error)"); return }
            #expect(text.contains("2 samples"))
        }
    }
}
