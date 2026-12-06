// RingTwistCameraTests — feature R03-G06-06 T-R03G0606-003 (agent A) (research D3, D8 lift L1; contract
// specs/r03-g06-06-touch-and-spatial-interaction/contracts/interaction.md). The camera form of `RingTwist` equals the
// explicit initializer called with `camera.viewProjection(aspect:)` and `camera.eye` for three cameras and two
// viewports; it is nil for a non-finite, zero or negative viewport; `usable(at:touchRadius:)` is nil strictly within
// the touch radius of the projected centre and the twist itself elsewhere; a clockwise quarter sweep seen from above
// about the axis (0, −1, 0) travels positive (research D3). Fixed inputs only, no randomness, no wall-clock asserts;
// plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct RingTwistCameraTests {
    // MARK: - Fixtures

    /// Three cameras above the ring plane: on +z tilted down, orbited off a moved target, and steeply from above.
    private static let cameras: [OrbitCamera] = [
        OrbitCamera(target: Vec3.zero, distance: 5, yaw: 0, pitch: 0.6),
        OrbitCamera(target: Vec3(0.5, 0.2, -0.3), distance: 7, yaw: 0.9, pitch: 0.35),
        OrbitCamera(target: Vec3.zero, distance: 4, yaw: -1.2, pitch: 1.1),
    ]

    /// A square viewport and a landscape tablet viewport, points.
    private static let viewports: [Vec2] = [Vec2(400, 400), Vec2(1194, 834)]

    private static let centre: Vec3 = Vec3(0, 0.18, 0)
    private static let axis: Vec3 = Vec3(0, -1, 0)
    private static let radius: Double = 1.0
    private static let touchRadius: Double = 22

    private func explicit(_ camera: OrbitCamera, _ viewport: Vec2) -> RingTwist? {
        RingTwist(centre: Self.centre, axis: Self.axis, radius: Self.radius, viewport: viewport,
                  viewProjection: camera.viewProjection(aspect: viewport.x / viewport.y), eye: camera.eye,
                  minimumExtent: Self.touchRadius)
    }

    private func cameraForm(_ camera: OrbitCamera, _ viewport: Vec2) -> RingTwist? {
        RingTwist(centre: Self.centre, axis: Self.axis, radius: Self.radius, camera: camera, viewport: viewport,
                  minimumExtent: Self.touchRadius)
    }

    // MARK: - Camera form

    @Test func cameraFormEqualsTheExplicitInitializer() throws {
        for camera in Self.cameras {
            for viewport in Self.viewports {
                let reference: RingTwist = try #require(explicit(camera, viewport))
                let lifted: RingTwist = try #require(cameraForm(camera, viewport))
                #expect(lifted == reference)
                #expect(lifted.centre.x.bitPattern == reference.centre.x.bitPattern)
                #expect(lifted.centre.y.bitPattern == reference.centre.y.bitPattern)
                #expect(lifted.extent.bitPattern == reference.extent.bitPattern)
                #expect(lifted.sense == reference.sense)
            }
        }
    }

    @Test func cameraFormIsNilForAnUnusableViewport() {
        let camera: OrbitCamera = Self.cameras[0]
        let viewports: [Vec2] = [
            Vec2(0, 400), Vec2(400, 0), Vec2(-400, 400), Vec2(400, -1),
            Vec2(Double.nan, 400), Vec2(400, Double.infinity), Vec2(-Double.infinity, 400),
        ]
        for viewport in viewports {
            #expect(cameraForm(camera, viewport) == nil)
        }
    }

    @Test func cameraFormKeepsTheExplicitNilCases() {
        let camera: OrbitCamera = Self.cameras[0]
        let viewport: Vec2 = Self.viewports[0]
        let flat: RingTwist? = RingTwist(centre: Self.centre, axis: Vec3.zero, radius: Self.radius, camera: camera,
                                         viewport: viewport, minimumExtent: Self.touchRadius)
        #expect(flat == nil)
        let tiny: RingTwist? = RingTwist(centre: Self.centre, axis: Self.axis, radius: 0.001, camera: camera,
                                         viewport: viewport, minimumExtent: Self.touchRadius)
        #expect(tiny == nil)
        let edgeOn: RingTwist? = RingTwist(centre: Vec3.zero, axis: Self.axis, radius: Self.radius,
                                           camera: OrbitCamera(target: Vec3.zero, distance: 5, yaw: 0, pitch: 0),
                                           viewport: viewport, minimumExtent: Self.touchRadius)
        #expect(edgeOn == nil)
    }

    // MARK: - Sense (research D3)

    @Test func clockwiseSweepFromAboveIsPositive() throws {
        for camera in Self.cameras {
            let twist: RingTwist = try #require(cameraForm(camera, Self.viewports[0]))
            #expect(twist.sense == -1)
            // A quarter circle of radius 100 pt, clockwise on the y-down screen (right of the centre to below it).
            var total: Double = 0
            var previous: Vec2 = twist.centre + Vec2(100, 0)
            for degree in 1...90 {
                let angle: Double = Double(degree) * Double.pi / 180
                let point: Vec2 = twist.centre + Vec2(100 * cos(angle), 100 * sin(angle))
                total += twist.travel(at: point, delta: point - previous)
                previous = point
            }
            #expect(total > 0)
            #expect(abs(total - 50 * Double.pi) < 1)
        }
    }

    // MARK: - Near-centre rule

    @Test func usableIsNilWithinTheTouchRadius() throws {
        let twist: RingTwist = try #require(cameraForm(Self.cameras[0], Self.viewports[0]))
        let offsets: [Vec2] = [Vec2(0, 0), Vec2(10, 0), Vec2(0, -21.9), Vec2(15, 15)]
        for offset in offsets {
            #expect(twist.usable(at: twist.centre + offset, touchRadius: Self.touchRadius) == nil)
        }
    }

    @Test func usableKeepsTheTwistOutsideTheTouchRadius() throws {
        let twist: RingTwist = try #require(cameraForm(Self.cameras[0], Self.viewports[0]))
        let offsets: [Vec2] = [Vec2(22, 0), Vec2(0, -30), Vec2(20, 20), Vec2(-100, 40)]
        for offset in offsets {
            #expect(twist.usable(at: twist.centre + offset, touchRadius: Self.touchRadius) == twist)
        }
        // A larger radius reaches further; a NaN touch compares false and keeps the twist (as the games' line).
        #expect(twist.usable(at: twist.centre + Vec2(30, 0), touchRadius: 44) == nil)
        #expect(twist.usable(at: Vec2(Double.nan, 0), touchRadius: Self.touchRadius) == twist)
    }
}
