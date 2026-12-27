// DispersionShadingTests — R04-F05 T-R04F05-015 (FR-R04F05-004; SC-R04F05-002; contracts/shaders.md §P2): the three
// rays of `DispersionShading.rays` against Snell's law, the mirror direction above each channel's critical angle, unit
// length over the whole range and the refusals in their order. Literals only, plain loops, no random source.
import Foundation
import Testing
import VisualCoreShaderSource

/// The dispersed rays against the law of refraction and their documented limits.
@Suite struct DispersionShadingTests {
    /// The facet normal of the plane cases, +z.
    static let up: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
    /// The refractive indices of red, green and blue.
    static let indices: [Double] = [1.50, 1.52, 1.54]
    /// The ratios of a ray that enters the glass.
    static let entering: SIMD3<Double> = SIMD3<Double>(1 / 1.50, 1 / 1.52, 1 / 1.54)
    /// The ratios of a ray that leaves the glass.
    static let leaving: SIMD3<Double> = SIMD3<Double>(1.50, 1.52, 1.54)

    /// The unit ray (sin θ, 0, −cos θ) that meets the facet `up` at `degrees`.
    static func ray(_ degrees: Double) -> SIMD3<Double> {
        let angle: Double = degrees * Double.pi / 180
        return SIMD3<Double>(sin(angle), 0, -cos(angle))
    }

    /// The angle of `ray` to −z in degrees; above 90 for a ray that goes back.
    static func degrees(_ ray: SIMD3<Double>) -> Double {
        atan2(ray.x, -ray.z) * 180 / Double.pi
    }

    /// The largest difference of a coordinate.
    static func distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let x: Double = abs(a.x - b.x)
        let y: Double = abs(a.y - b.y)
        let z: Double = abs(a.z - b.z)
        return max(x, max(y, z))
    }

    /// The rays in the order red, green, blue.
    static func channels(_ rays: DispersedRays) -> [SIMD3<Double>] {
        [rays.red, rays.green, rays.blue]
    }

    /// The error of a refused call, or nil when it gave rays.
    static func refusal(_ incident: SIMD3<Double>, _ normal: SIMD3<Double>,
                        _ ratios: SIMD3<Double>) -> DispersionError? {
        do {
            _ = try DispersionShading.rays(incident: incident, normal: normal, ratios: ratios)
            return nil
        } catch {
            return error
        }
    }

    /// 60° into glass gives 35.264°, 34.733° and 34.219°, in the plane of ray and normal.
    @Test func threeAnglesAtSixtyDegrees() throws {
        let rays: DispersedRays = try DispersionShading.rays(incident: Self.ray(60), normal: Self.up,
                                                             ratios: Self.entering)
        let wanted: [Double] = [35.264, 34.733, 34.219]
        let got: [SIMD3<Double>] = Self.channels(rays)
        for channel in 0..<3 {
            let angle: Double = Self.degrees(got[channel])
            #expect(abs(angle - wanted[channel]) <= 0.001, "channel \(channel): \(angle)")
            #expect(got[channel].y == 0)
        }
    }

    /// At 41° from inside red and green leave by Snell's law and only blue is totally reflected.
    @Test func blueAloneIsReflectedAtFortyOne() throws {
        let incident: SIMD3<Double> = Self.ray(41)
        let rays: DispersedRays = try DispersionShading.rays(incident: incident, normal: Self.up,
                                                             ratios: Self.leaving)
        let got: [SIMD3<Double>] = Self.channels(rays)
        for channel in 0..<2 {
            let sine: Double = Self.indices[channel] * incident.x
            let wanted: Double = asin(sine) * 180 / Double.pi
            #expect(got[channel].z < 0, "channel \(channel) leaves the glass")
            #expect(abs(Self.degrees(got[channel]) - wanted) <= 1e-9, "channel \(channel)")
        }
        let mirror: SIMD3<Double> = SIMD3<Double>(incident.x, 0, -incident.z)
        #expect(Self.distance(rays.blue, mirror) <= 1e-12)
    }

    /// Three equal ratios give three rays that are equal bit for bit, below and above the critical angle.
    @Test func equalRatiosGiveEqualRays() throws {
        let normal: SIMD3<Double> = SIMD3<Double>(0.36, 0.48, 0.8)
        var compared: Int = 0
        for ratio in [0.5, 1 / 1.52, 1, 1.52, 2] as [Double] {
            for step in 0..<18 {
                let incident: SIMD3<Double> = Self.ray(Double(step) * 5)
                let rays: DispersedRays = try DispersionShading.rays(incident: incident, normal: normal,
                                                                     ratios: SIMD3<Double>(repeating: ratio))
                #expect(rays.red == rays.green && rays.green == rays.blue, "ratio \(ratio), step \(step)")
                compared += 1
            }
        }
        #expect(compared == 90)
    }

    /// Each channel refracts 0.01° below its own critical angle and takes the mirror direction 0.01° above it.
    @Test func mirrorAboveTheCriticalAngle() throws {
        let wanted: [Double] = [41.81, 41.14, 40.49]
        for channel in 0..<3 {
            let critical: Double = asin(1 / Self.indices[channel]) * 180 / Double.pi
            #expect(abs(critical - wanted[channel]) <= 0.005, "channel \(channel): \(critical)")
            let above: SIMD3<Double> = Self.ray(critical + 0.01)
            let reflected: DispersedRays = try DispersionShading.rays(incident: above, normal: Self.up,
                                                                      ratios: Self.leaving)
            let mirror: SIMD3<Double> = SIMD3<Double>(above.x, 0, -above.z)
            #expect(Self.distance(Self.channels(reflected)[channel], mirror) <= 1e-12, "channel \(channel)")
            let below: DispersedRays = try DispersionShading.rays(incident: Self.ray(critical - 0.01), normal: Self.up,
                                                                  ratios: Self.leaving)
            #expect(Self.channels(below)[channel].z < 0, "channel \(channel) still leaves the glass")
        }
    }

    /// A normal and its negative give the same rays bit for bit, and those rays go on through the facet.
    @Test func normalIsTurnedAgainstTheRay() throws {
        let normal: SIMD3<Double> = SIMD3<Double>(0.36, 0.48, 0.8)
        for step in 0..<17 {
            let incident: SIMD3<Double> = Self.ray(Double(step) * 5)
            let front: DispersedRays = try DispersionShading.rays(incident: incident, normal: normal,
                                                                  ratios: Self.entering)
            let back: DispersedRays = try DispersionShading.rays(incident: incident, normal: -normal,
                                                                 ratios: Self.entering)
            #expect(front == back, "step \(step)")
            let side: Double = (incident * normal).sum()
            for ray in Self.channels(front) {
                let through: Double = (ray * normal).sum()
                #expect(through * side > 0, "step \(step) stays on its side")
            }
        }
    }

    /// A ray along the normal keeps its direction for every ratio, from both sides.
    @Test func rayAlongTheNormalPassesStraight() throws {
        let normal: SIMD3<Double> = SIMD3<Double>(0.36, 0.48, 0.8)
        for ratios in [Self.entering, Self.leaving, SIMD3<Double>(0.5, 1, 2)] {
            for sign in [-1, 1] as [Double] {
                let incident: SIMD3<Double> = normal * sign
                let rays: DispersedRays = try DispersionShading.rays(incident: incident * 3, normal: normal,
                                                                     ratios: ratios)
                for ray in Self.channels(rays) {
                    #expect(Self.distance(ray, incident) <= 1e-12)
                }
            }
        }
    }

    /// Every direction has length 1 within 1e-12, over angles, ratios and vector lengths from 1e-10 to 1e150.
    @Test func directionsAreUnitVectors() throws {
        var worst: Double = 0
        var count: Int = 0
        for length in [1e-10, 1, 1e150] as [Double] {
            for degree in 0..<90 {
                let incident: SIMD3<Double> = Self.ray(Double(degree)) * (length * 1.0000001)
                for step in 0..<16 {
                    let ratio: Double = 0.5 + 0.1 * Double(step)
                    let ratios: SIMD3<Double> = SIMD3<Double>(ratio, min(ratio + 0.02, 2), min(ratio + 0.04, 2))
                    let rays: DispersedRays = try DispersionShading.rays(incident: incident, normal: Self.up * length,
                                                                         ratios: ratios)
                    for ray in Self.channels(rays) {
                        let squared: Double = (ray * ray).sum()
                        worst = max(worst, abs(squared.squareRoot() - 1))
                        count += 1
                    }
                }
            }
        }
        #expect(count == 3 * 90 * 16 * 3)
        #expect(worst <= 1e-12, "worst \(worst)")
    }

    /// The first failing check names the error: incident, normal, then the ratios of red, green and blue.
    @Test func refusalsInOrder() {
        let good: SIMD3<Double> = Self.ray(30)
        let ratios: SIMD3<Double> = Self.entering
        let bad: [SIMD3<Double>] = [.zero, SIMD3<Double>(0, 0, 1e-11), SIMD3<Double>(0, 1e155, 0),
                                    SIMD3<Double>(.nan, 0, 1), SIMD3<Double>(0, .infinity, 1)]
        let outside: SIMD3<Double> = SIMD3<Double>(repeating: 3)
        for vector in bad {
            #expect(Self.refusal(vector, Self.up, ratios) == .incident)
            #expect(Self.refusal(good, vector, ratios) == .normal)
            #expect(Self.refusal(vector, vector, outside) == .incident)
            #expect(Self.refusal(good, vector, outside) == .normal)
        }
        #expect(Self.refusal(good, Self.up, outside) == .ratio(channel: 0, value: 3))
        for channel in 0..<3 {
            for value in [(0.5).nextDown, (2.0).nextUp, -1, .infinity] as [Double] {
                var changed: SIMD3<Double> = ratios
                changed[channel] = value
                #expect(Self.refusal(good, Self.up, changed) == .ratio(channel: channel, value: value))
            }
            var missing: SIMD3<Double> = ratios
            missing[channel] = .nan
            var named: Int = -1
            if case .ratio(let index, let value)? = Self.refusal(good, Self.up, missing), value.isNaN { named = index }
            #expect(named == channel)
            for value in [0.5, 2] as [Double] {
                var limit: SIMD3<Double> = ratios
                limit[channel] = value
                #expect(Self.refusal(good, Self.up, limit) == nil)
            }
        }
    }
}
