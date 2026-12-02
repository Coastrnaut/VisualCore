// HarmonicKernelTests — feature R03-F03 T-R03F03-002 (FR-R03F03-001 … 004; SC-R03F03-001, SC-R03F03-002,
// SC-R03F03-005; clarifications 1, 2 and 5; research D1, D2).
// Test data uses explicit types and plain loops (CI type-check rule). Every comparison with a real value uses a Double
// reference (Foundation sin/cos) within the kernel's stated bound, never golden integers; the one golden value is the
// 4,096-sample path hash.
import Foundation
import Testing
@testable import VisualCoreMath

@Suite struct HarmonicKernelTests {
    /// SHA-256 of the fixed path's samples at ticks 0 ..< 4,096, recorded from the first host run on 2026-12-01; it
    /// equals the value an independent exact emulation of the integer algorithm predicted before that run.
    static let goldenPathHash: String = "c32827a52c7b2d0b3abd808abffbce53b16b8ac7083622feca1f2c83b0382abd"

    private static let q30: Double = 1_073_741_824

    /// The fixed 3-axis path: explicit literal harmonics including the amplitude, frequency and phase extremes.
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

    /// The real-valued sum times 2³⁰, from Double sin of the integer phase argument.
    private static func reference(_ harmonics: [Harmonic], tick: Int64) -> Double {
        var total: Double = 0
        for harmonic in harmonics {
            let argument: Int64 = (Int64(harmonic.frequency) * tick + Int64(harmonic.phase)) % 65_536
            let angle: Double = 2 * Double.pi * Double(argument) / 65_536
            total += Double(harmonic.amplitude) * sin(angle) * q30
        }
        return total
    }

    private static func same(_ a: (sin: Int64, cos: Int64), _ b: (sin: Int64, cos: Int64)) -> Bool {
        a.sin == b.sin && a.cos == b.cos
    }

    @Test func sinCosIsWithinBoundAtEveryPhase() {
        let bound: Double = Double(HarmonicKernel.sinCosBound)
        #expect(HarmonicKernel.sinCosBound == 1 << 4)
        var worst: Double = 0
        var violations: Int = 0
        var outOfRange: Int = 0
        for p in 0..<65_536 {
            let phase: Int64 = Int64(p)
            let value: (sin: Int64, cos: Int64) = HarmonicKernel.sinCos(phase: phase)
            let angle: Double = 2 * Double.pi * Double(p) / 65_536
            let sinError: Double = abs(Double(value.sin) - sin(angle) * Self.q30)
            let cosError: Double = abs(Double(value.cos) - cos(angle) * Self.q30)
            worst = max(worst, max(sinError, cosError))
            if sinError > bound || cosError > bound { violations += 1 }
            if abs(value.sin) > HarmonicKernel.one || abs(value.cos) > HarmonicKernel.one { outOfRange += 1 }
        }
        #expect(violations == 0, "worst error \(worst) Q30 units")
        #expect(outOfRange == 0)
    }

    @Test func quarterTurnsAreExact() {
        let one: Int64 = HarmonicKernel.one
        #expect(one == 1_073_741_824)
        #expect(Self.same(HarmonicKernel.sinCos(phase: 0), (0, one)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: 16_384), (one, 0)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: 32_768), (0, -one)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: 49_152), (-one, 0)))
    }

    @Test func phasesWrapModuloACircle() {
        #expect(HarmonicKernel.phaseUnits == 65_536)
        #expect(Self.same(HarmonicKernel.sinCos(phase: 65_536), HarmonicKernel.sinCos(phase: 0)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: -1), HarmonicKernel.sinCos(phase: 65_535)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: -65_536), HarmonicKernel.sinCos(phase: 0)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: -16_384), HarmonicKernel.sinCos(phase: 49_152)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: 3 * 65_536 + 1_234), HarmonicKernel.sinCos(phase: 1_234)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: -5 * 65_536 + 777), HarmonicKernel.sinCos(phase: 777)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: Int64.max), HarmonicKernel.sinCos(phase: 65_535)))
        #expect(Self.same(HarmonicKernel.sinCos(phase: Int64.min), HarmonicKernel.sinCos(phase: 0)))
    }

    @Test func fixedPathFirstSamplesMatchReference() throws {
        let path: HarmonicPath = try Self.fixedPath()
        let samples: [HarmonicSample] = try path.samples(ticks: 0..<4)
        #expect(samples.count == 4)
        let boundX: Double = Double(HarmonicKernel.errorBound(path.x))
        let boundY: Double = Double(HarmonicKernel.errorBound(path.y))
        let boundZ: Double = Double(HarmonicKernel.errorBound(path.z))
        #expect(HarmonicKernel.errorBound(path.x) == 3 * 20_000 * 16)
        #expect(HarmonicKernel.errorBound(path.z) == 3 * 32_768 * 16)
        for index in 0..<samples.count {
            let sample: HarmonicSample = samples[index]
            let tick: Int64 = Int64(index)
            #expect(sample.tick == tick)
            #expect(abs(Double(sample.x) - Self.reference(path.x, tick: tick)) <= boundX)
            #expect(abs(Double(sample.y) - Self.reference(path.y, tick: tick)) <= boundY)
            #expect(abs(Double(sample.z) - Self.reference(path.z, tick: tick)) <= boundZ)
            #expect(try HarmonicKernel.sum(path.x, tick: tick) == sample.x)
        }
    }

    @Test func goldenPathHashMatches() throws {
        let path: HarmonicPath = try Self.fixedPath()
        let hash: String = try path.hash(ticks: 0..<4_096)
        #expect(hash.count == 64)
        let again: String = try path.hash(ticks: 0..<4_096)
        #expect(hash == again)
        #expect(hash == Self.goldenPathHash)
    }

    @Test func errorBoundHoldsForTenThousandPoints() throws {
        let path: HarmonicPath = try Self.fixedPath()
        let samples: [HarmonicSample] = try path.samples(ticks: 0..<10_000)
        #expect(samples.count == 10_000)
        let boundX: Double = Double(HarmonicKernel.errorBound(path.x))
        let boundY: Double = Double(HarmonicKernel.errorBound(path.y))
        let boundZ: Double = Double(HarmonicKernel.errorBound(path.z))
        var violations: Int = 0
        var worst: Double = 0
        for sample in samples {
            let dx: Double = abs(Double(sample.x) - Self.reference(path.x, tick: sample.tick))
            let dy: Double = abs(Double(sample.y) - Self.reference(path.y, tick: sample.tick))
            let dz: Double = abs(Double(sample.z) - Self.reference(path.z, tick: sample.tick))
            worst = max(worst, max(dx / boundX, max(dy / boundY, dz / boundZ)))
            if dx > boundX || dy > boundY || dz > boundZ { violations += 1 }
        }
        #expect(violations == 0, "worst error \(worst) of the bound")
    }

    @Test func outOfRangeInputIsRefused() throws {
        let good: Harmonic = Harmonic(amplitude: 100, frequency: 1, phase: 0)
        var nine: [Harmonic] = []
        for _ in 0..<9 { nine.append(good) }
        let empty: [Harmonic] = []
        #expect(throws: HarmonicError.count(0)) { try HarmonicKernel.sum(empty, tick: 0) }
        #expect(throws: HarmonicError.count(9)) { try HarmonicKernel.sum(nine, tick: 0) }
        let loud: [Harmonic] = [Harmonic(amplitude: 32_769, frequency: 1, phase: 0)]
        #expect(throws: HarmonicError.amplitude(32_769)) { try HarmonicKernel.sum(loud, tick: 0) }
        let fast: [Harmonic] = [Harmonic(amplitude: 1, frequency: 1_025, phase: 0)]
        #expect(throws: HarmonicError.frequency(1_025)) { try HarmonicKernel.sum(fast, tick: 0) }
        let turned: [Harmonic] = [Harmonic(amplitude: 1, frequency: 1, phase: 65_536)]
        #expect(throws: HarmonicError.phase(65_536)) { try HarmonicKernel.sum(turned, tick: 0) }
        let single: [Harmonic] = [good]
        #expect(throws: HarmonicError.tick(-1)) { try HarmonicKernel.sum(single, tick: -1) }
        #expect(throws: HarmonicError.tick(2_147_483_648)) { try HarmonicKernel.sum(single, tick: 2_147_483_648) }

        #expect(throws: HarmonicError.count(0)) { try HarmonicPath(x: single, y: single, z: empty) }
        #expect(throws: HarmonicError.count(9)) { try HarmonicPath(x: nine, y: single, z: single) }
        #expect(throws: HarmonicError.amplitude(32_769)) { try HarmonicPath(x: single, y: loud, z: single) }
        #expect(throws: HarmonicError.frequency(1_025)) { try HarmonicPath(x: single, y: single, z: fast) }
        #expect(throws: HarmonicError.phase(65_536)) { try HarmonicPath(x: turned, y: single, z: single) }
        let path: HarmonicPath = try HarmonicPath(x: single, y: single, z: single)
        #expect(throws: HarmonicError.tick(-1)) { try path.samples(ticks: -1..<4) }
        #expect(throws: HarmonicError.tick(-1)) { try path.hash(ticks: -1..<4) }
        #expect(throws: HarmonicError.tick(2_147_483_648)) { try path.samples(ticks: 0..<2_147_483_649) }
    }

    @Test func rangeEdgesAreAccepted() throws {
        let edges: [Harmonic] = [
            Harmonic(amplitude: -32_768, frequency: 0, phase: 0),
            Harmonic(amplitude: 32_768, frequency: 1_024, phase: 65_535),
        ]
        let path: HarmonicPath = try HarmonicPath(x: edges, y: edges, z: edges)
        let last: Int64 = 2_147_483_647
        let tail: [HarmonicSample] = try path.samples(ticks: last..<(last + 1))
        #expect(tail.count == 1)
        #expect(try HarmonicKernel.sum(edges, tick: last) == tail[0].x)
        let error: Double = abs(Double(tail[0].x) - Self.reference(edges, tick: last))
        #expect(error <= Double(HarmonicKernel.errorBound(edges)))
        #expect(try path.samples(ticks: 5..<5).isEmpty)
        #expect(HarmonicKernel.errorBound([]) == 0)
    }
}
