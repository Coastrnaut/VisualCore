// ShaderTwinDigestTests — R04-F05 T-R04F05-029 (FR-R04F05-004 … 006, 008, 010; SC-R04F05-002 … 004; data-model.md
// §Twin digest layout): one digest over 264 values of the shader twins of this feature. The literal comes from the
// independent model, not from this code, so another value means that a twin is wrong; it is never recorded anew without
// a change of contract, twin and shader together. The same digest holds in debug, in release and on iOS. No random
// source, no clock.
import Foundation
import Testing
@testable import VisualCoreShaderSource

/// The twins of dispersion, contour, vertex motion and peak cap against the digest of the independent model.
@Suite struct ShaderTwinDigestTests {
    /// The digest the independent model predicts for the 264 values.
    static let expected: String = "d6627d0e4263027aefb35f83f486a5e15b4521193b184b7c109a2eb35b07982b"

    /// The three coordinates of `v` appended to `values` in the order x, y, z.
    static func append(_ v: SIMD3<Double>, to values: inout [Double]) {
        values.append(v.x)
        values.append(v.y)
        values.append(v.z)
    }

    /// Group 1, 45 values: the red, green and blue rays of five angles and ratio sets on the normal (0, 0, 1).
    ///
    /// - Throws: `DispersionError` (never, the values are in range).
    static func dispersion() throws -> [Double] {
        let outside: SIMD3<Double> = SIMD3<Double>(1 / 1.50, 1 / 1.52, 1 / 1.54)
        let inside: SIMD3<Double> = SIMD3<Double>(1.50, 1.52, 1.54)
        let degrees: [Double] = [60, 41, 0, 30, 85]
        let ratios: [SIMD3<Double>] = [
            outside, inside, inside, SIMD3<Double>(1, 1, 1), SIMD3<Double>(0.5, 1, 2)
        ]
        var values: [Double] = []
        for index in 0..<degrees.count {
            let angle: Double = degrees[index] * Double.pi / 180
            let incident: SIMD3<Double> = SIMD3<Double>(sin(angle), 0, -cos(angle))
            let rays: DispersedRays = try DispersionShading.rays(incident: incident, normal: SIMD3<Double>(0, 0, 1),
                                                                 ratios: ratios[index])
            append(rays.red, to: &values)
            append(rays.green, to: &values)
            append(rays.blue, to: &values)
        }
        return values
    }

    /// Group 2, 30 values: spacing 1 and half width 0.1; five footprints (outer) and six values (inner).
    ///
    /// - Throws: `ContourError` (never, the values are in range).
    static func contour() throws -> [Double] {
        let footprints: [Double] = [0.05, 0.2, 0.3, 0.5, 2]
        let places: [Double] = [0, 0.125, 0.3, 0.5, -1.25, 7.1]
        var values: [Double] = []
        for footprint in footprints {
            for place in places {
                values.append(try ContourShading.value(place, spacing: 1, halfWidth: 0.1, footprint: footprint))
            }
        }
        return values
    }

    /// The points of groups 3 and 4.
    static let points: [SIMD3<Double>] = [
        SIMD3<Double>(1, 2, 3), SIMD3<Double>(-4, 0.5, 2), SIMD3<Double>(0, 0, 0)
    ]
    /// The normals that belong to ``points``, pair by pair.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1), SIMD3<Double>(0.6, 0, 0.8), SIMD3<Double>(0.36, 0.48, 0.8)
    ]

    /// Group 3, 81 values: M1, M2, M3 (outer), three pairs of point and normal; position, normal, original.
    ///
    /// - Throws: `VertexMotionError` (never, the values are in range).
    static func moves() throws -> [Double] {
        let forms: [VertexMotion.Move] = [
            try VertexMotion.Move(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 0, 1), angle: 0.9),
            try VertexMotion.Move(centre: SIMD3<Double>(0, 0.1, 0), axis: SIMD3<Double>(1, 2, 2) / 3, angle: -2.1,
                                  growth: 0.6, shift: SIMD3<Double>(0.2, -0.1, 0.3)),
            try VertexMotion.Move(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: SIMD3<Double>(2, -1, 2) / 3, angle: 3.0,
                                  growth: 1.5, shift: SIMD3<Double>(-0.3, 0.2, 0))
        ]
        var values: [Double] = []
        for form in forms {
            for index in 0..<points.count {
                append(form.position(points[index]), to: &values)
                append(form.normal(normals[index]), to: &values)
                append(form.original(points[index]), to: &values)
            }
        }
        return values
    }

    /// Group 4, 81 values: T1, T2, T3 (outer), the same pairs and order.
    ///
    /// - Throws: `VertexMotionError` (never, the values are in range).
    static func twists() throws -> [Double] {
        let forms: [VertexMotion.Twist] = [
            try VertexMotion.Twist(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 1, 0), rate: 1.5),
            try VertexMotion.Twist(centre: SIMD3<Double>(0, 0.1, 0), axis: SIMD3<Double>(1, 2, 2) / 3, rate: -3.0),
            try VertexMotion.Twist(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: SIMD3<Double>(2, -1, 2) / 3, rate: 2.5)
        ]
        var values: [Double] = []
        for form in forms {
            for index in 0..<points.count {
                append(form.position(points[index]), to: &values)
                append(form.normal(normals[index], at: points[index]), to: &values)
                append(form.original(points[index]), to: &values)
            }
        }
        return values
    }

    /// Group 5, 27 values: three colours (outer) under the peak caps 1, 0 and NaN.
    static func peakCaps() -> [Double] {
        let colours: [SIMD3<Double>] = [
            SIMD3<Double>(2, 1, 0.5), SIMD3<Double>(0.2, 0.1, 0), SIMD3<Double>(0, 0, 3)
        ]
        let caps: [Double] = [1, 0, .nan]
        var values: [Double] = []
        for colour in colours {
            for cap in caps { append(LitShading.capPeak(colour, cap: cap), to: &values) }
        }
        return values
    }

    /// The bytes of `values`: each times 1e9, rounded half away from zero, as a little-endian `Int64`.
    static func bytes(of values: [Double]) -> [UInt8] {
        var out: [UInt8] = []
        out.reserveCapacity(values.count * 8)
        for value in values {
            let scaled: Double = (value * 1e9).rounded(.toNearestOrAwayFromZero)
            let bits: UInt64 = UInt64(bitPattern: Int64(scaled))
            for shift in 0..<8 { out.append(UInt8(truncatingIfNeeded: bits >> UInt64(8 * shift))) }
        }
        return out
    }

    /// The five groups have 45, 30, 81, 81 and 27 values, and their digest is the model's.
    @Test func twinDigestEqualsTheModel() throws {
        let groups: [[Double]] = [
            try Self.dispersion(), try Self.contour(), try Self.moves(), try Self.twists(), Self.peakCaps()
        ]
        let counts: [Int] = [45, 30, 81, 81, 27]
        var values: [Double] = []
        for index in 0..<groups.count {
            #expect(groups[index].count == counts[index], "group \(index + 1)")
            for value in groups[index] { try #require(value.isFinite, "group \(index + 1)") }
            values.append(contentsOf: groups[index])
        }
        #expect(values.count == 264)
        let digest: String = SHA256.hex(of: Self.bytes(of: values))
        print("PROBE round4-twins sha256=\(digest) values=\(values.count)")
        #expect(digest == Self.expected)
    }
}
