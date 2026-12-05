// LightPlaneTests — feature R03-G05-05 T-R03G0505-037 (agent K): `LightPlane` equals the five lit look tests' copies
// bit for bit (the copies' formulas written out here) over the 32-point grids of both spans and the two standard
// keys, keeps Color Alchemy Spires' zero-vector variant behind `zeroBelow`, and checks channels as the copies did.
// No clock, no random source.
import Foundation
import Testing
import VisualCoreTestSupport

/// The copies' `normalized(_:)` (Harmonic Archipelago, Prism Symphony, Ripple Clockwork, Harmonic Helix).
private func copiedNormalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
    let length: Double = (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot()
    return v / length
}

/// Color Alchemy Spires' `normalized(_:)`: zero below 1e-20 (`LitShading.zeroLengthSquared`).
private func copiedZeroNormalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
    let squared: Double = v.x * v.x + v.y * v.y + v.z * v.z
    guard squared >= 1e-20 else { return SIMD3<Double>(0, 0, 0) }
    return v / squared.squareRoot()
}

/// Ripple Clockwork's and Harmonic Helix's `perpendicular(to:)`, the cross written inline.
private func copiedPerpendicular(_ l: SIMD3<Double>) -> SIMD3<Double> {
    let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
    let cross: SIMD3<Double> = SIMD3<Double>(l.y * up.z - l.z * up.y, l.z * up.x - l.x * up.z,
                                             l.x * up.y - l.y * up.x)
    return copiedNormalized(cross)
}

/// True when two vectors are bit-equal channel by channel.
private func bitEqual(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Bool {
    a.x.bitPattern == b.x.bitPattern && a.y.bitPattern == b.y.bitPattern && a.z.bitPattern == b.z.bitPattern
}

@Suite struct LightPlaneTests {
    /// The standard keys of Color Alchemy Spires / Prism Symphony and Ripple Clockwork / Harmonic Helix.
    static let keys: [SIMD3<Double>] = [SIMD3<Double>(0.35, -0.45, 0.82), SIMD3<Double>(-0.4, -0.5, 0.77)]

    @Test func gridAnglesEqualTheCopies() {
        let gridSize: Int = 32
        var mismatches: Int = 0
        for i in 0..<gridSize {
            let full: Double = Double.pi * Double(i) / Double(gridSize - 1)
            let half: Double = Double.pi / 2 * Double(i) / Double(gridSize - 1)
            if LightPlane.gridAngle(i, span: Double.pi, count: gridSize).bitPattern != full.bitPattern {
                mismatches += 1
            }
            if LightPlane.gridAngle(i, span: Double.pi / 2, count: gridSize).bitPattern != half.bitPattern {
                mismatches += 1
            }
        }
        #expect(mismatches == 0)
        #expect(LightPlane.gridAngle(0, span: Double.pi / 2, count: 32) == 0)
    }

    @Test func sweepEqualsTheCopies() {
        var mismatches: Int = 0
        var points: Int = 0
        for key in Self.keys {
            let l: SIMD3<Double> = LightPlane.normalized(key)
            let lZero: SIMD3<Double> = LightPlane.normalized(key, zeroBelow: 1e-20)
            if !bitEqual(l, copiedNormalized(key)) || !bitEqual(lZero, copiedZeroNormalized(key)) { mismatches += 1 }
            let p: SIMD3<Double> = LightPlane.perpendicular(to: l)
            if !bitEqual(p, copiedPerpendicular(l)) { mismatches += 1 }
            if !bitEqual(LightPlane.perpendicular(to: l, zeroBelow: 1e-20), p) { mismatches += 1 }
            for span in [Double.pi, Double.pi / 2] {
                for i in 0..<32 {
                    let angle: Double = span * Double(i) / 31
                    let copied: SIMD3<Double> = l * cos(angle) + p * sin(angle)
                    if !bitEqual(LightPlane.inPlane(l, p, angle: LightPlane.gridAngle(i, span: span, count: 32)),
                                 copied) {
                        mismatches += 1
                    }
                    points += 1
                }
            }
        }
        #expect(mismatches == 0)
        #expect(points == 128)
    }

    @Test func zeroVectorVariants() {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        #expect(LightPlane.normalized(zero, zeroBelow: 1e-20) == zero)
        #expect(LightPlane.normalized(SIMD3<Double>(1e-11, 0, 0), zeroBelow: 1e-20) == zero)
        #expect(LightPlane.normalized(SIMD3<Double>(.nan, 0, 0), zeroBelow: 1e-20) == zero)
        let plain: SIMD3<Double> = LightPlane.normalized(zero)
        #expect(plain.x.isNaN && plain.y.isNaN && plain.z.isNaN)
        #expect(LightPlane.normalized(SIMD3<Double>(0, 0, 2)) == SIMD3<Double>(0, 0, 1))
        #expect(LightPlane.perpendicular(to: SIMD3<Double>(0, 1, 0), zeroBelow: 1e-20) == zero)
    }

    @Test func crossAndPerpendicular() {
        #expect(LightPlane.cross(SIMD3<Double>(1, 0, 0), SIMD3<Double>(0, 1, 0)) == SIMD3<Double>(0, 0, 1))
        #expect(LightPlane.up == SIMD3<Double>(0, 1, 0))
        for key in Self.keys {
            let l: SIMD3<Double> = LightPlane.normalized(key)
            let p: SIMD3<Double> = LightPlane.perpendicular(to: l)
            #expect(abs((l * p).sum()) < 1e-15)
            #expect(abs((p * p).sum() - 1) < 1e-15)
        }
    }

    @Test func channelChecks() {
        #expect(LightPlane.inUnitRange(SIMD3<Double>(0, 0.5, 1)))
        #expect(!LightPlane.inUnitRange(SIMD3<Double>(0, 0.5, 1.000_001)))
        #expect(!LightPlane.inUnitRange(SIMD3<Double>(-0.1, 0.5, 1)))
        #expect(!LightPlane.inUnitRange(SIMD3<Double>(.nan, 0.5, 1)))
        #expect(LightPlane.isFinite(SIMD3<Double>(-3, 7, 1e300)))
        #expect(!LightPlane.isFinite(SIMD3<Double>(0, .infinity, 0)))
        #expect(!LightPlane.isFinite(SIMD3<Double>(0, 0, .nan)))
    }
}
