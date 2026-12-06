// SphereFramingReframedTests — feature R03-G06-06 T-R03G0606-005 (agent B; research D8 lift L7; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). `SphereFraming.reframed`: an orbit at its
// authored view becomes the authored orbit of the new aspect's limits; a moved orbit keeps its yaw, pitch and distance
// (clamped into the new ranges) over the new limits. Equal, bit for bit, to the body of Harmonic Archipelago's and
// Color Alchemy Spires' `reframe(viewport:)` (rebuilt inline) on a grid of orbits and aspects. Fixed inputs, plain
// loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SphereFramingReframedTests {
    private static let centre: Vec3 = Vec3(0.25, -1.5, 3)
    private static let radius: Double = 2.75
    private static let portrait: Double = 390.0 / 844.0
    private static let landscape: Double = 844.0 / 390.0

    /// The body of Archipelago's and Spires' `reframe(viewport:)` after their guards, rebuilt.
    private static func gameBody(_ old: BoundedOrbit, aspect: Double) -> BoundedOrbit {
        let atAuthored: Bool = old.yaw == old.limits.authoredYaw && old.pitch == old.limits.authoredPitch
            && old.distance == old.limits.authoredDistance
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: centre, radius: radius, aspect: aspect)
        var orbit: BoundedOrbit = BoundedOrbit(limits: limits)
        if !atAuthored {
            orbit.orbit(dYaw: old.yaw - limits.authoredYaw, dPitch: old.pitch - limits.authoredPitch)
            orbit.setDistance(old.distance)
        }
        return orbit
    }

    private static func orbit(aspect: Double) -> BoundedOrbit {
        BoundedOrbit(limits: SphereFraming.orbitLimits(centre: centre, radius: radius, aspect: aspect))
    }

    @Test func anAuthoredOrbitBecomesTheNewFirstView() {
        let pairs: [(Double, Double)] = [(Self.landscape, Self.portrait), (Self.portrait, Self.landscape),
                                         (1, 0.5), (0.5, 0.25), (Self.portrait, Self.portrait)]
        for pair in pairs {
            let old: BoundedOrbit = Self.orbit(aspect: pair.0)
            let new: BoundedOrbit = SphereFraming.reframed(old, centre: Self.centre, radius: Self.radius,
                                                           aspect: pair.1)
            #expect(new == Self.orbit(aspect: pair.1), "\(pair)")
            #expect(!new.isMoved)
            #expect(new.distance == SphereFraming.authoredDistance(radius: Self.radius, aspect: pair.1))
        }
    }

    @Test func aMovedOrbitKeepsItsOffsetsAndDistance() {
        var old: BoundedOrbit = Self.orbit(aspect: Self.landscape)
        old.orbit(dYaw: 0.4, dPitch: -0.2)
        old.setDistance(3 * Self.radius)
        let new: BoundedOrbit = SphereFraming.reframed(old, centre: Self.centre, radius: Self.radius,
                                                       aspect: Self.portrait)
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: Self.centre, radius: Self.radius,
                                                            aspect: Self.portrait)
        #expect(new.limits == limits)
        #expect(new.yaw == old.yaw)
        #expect(new.pitch == old.pitch)
        #expect(new.distance == 3 * Self.radius)
        #expect(new.isMoved)
    }

    @Test func aMovedOrbitIsClampedIntoTheNewRanges() {
        var old: BoundedOrbit = Self.orbit(aspect: 0.25)
        let upper: Double = old.limits.distance.upperBound
        #expect(upper > 4 * Self.radius)
        old.setDistance(upper)
        let new: BoundedOrbit = SphereFraming.reframed(old, centre: Self.centre, radius: Self.radius,
                                                       aspect: Self.landscape)
        #expect(new.distance == 4 * Self.radius, "clamped to the landscape range 1.2 r … 4 r")
        #expect(new.yaw == old.yaw)
        #expect(new.pitch == old.pitch)
    }

    @Test func equalsTheGameBodyOnAGrid() {
        let aspects: [Double] = [0.1, 0.25, Self.portrait, 0.75, 1, Self.landscape, Double.nan, 0, -1]
        let yaws: [Double] = [0, 0.3, -2, 5]
        let pitches: [Double] = [0, -0.6, 1.5]
        let distances: [Double] = [0, 1, 1.5, 3, 20]
        var compared: Int = 0
        for from in aspects {
            for to in aspects {
                let authored: BoundedOrbit = Self.orbit(aspect: from)
                #expect(SphereFraming.reframed(authored, centre: Self.centre, radius: Self.radius, aspect: to)
                            == Self.gameBody(authored, aspect: to), "authored \(from) → \(to)")
                for dYaw in yaws {
                    for dPitch in pitches {
                        for factor in distances {
                            var old: BoundedOrbit = authored
                            old.orbit(dYaw: dYaw, dPitch: dPitch)
                            old.setDistance(factor * Self.radius)
                            let shared: BoundedOrbit = SphereFraming.reframed(old, centre: Self.centre,
                                                                              radius: Self.radius, aspect: to)
                            #expect(shared == Self.gameBody(old, aspect: to), "\(from) → \(to)")
                            compared += 1
                        }
                    }
                }
            }
        }
        #expect(compared == 81 * 60)
    }
}
