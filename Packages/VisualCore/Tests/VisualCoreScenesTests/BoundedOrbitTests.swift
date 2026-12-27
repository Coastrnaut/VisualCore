// BoundedOrbitTests — feature R03-F08 T-R03F08-003 (FR-R03F08-001 to FR-R03F08-003, FR-R03F08-011; SC-R03F08-001;
// clarification 1). The bounded orbit and the gesture map: 1,000 fixed gesture outcomes stay inside the limits, a long
// drag stops at the yaw limit, a double tap restores the authored view exactly, Reduce Motion makes the reset
// instant, cumulative drag translations apply only their change, a pinch divides the start distance, ignored input
// changes nothing, the camera equals a hand-built `OrbitCamera` (rays included), and every refusal carries its
// `r3-f08.*` code. Fixed inputs only, no randomness, no wall-clock asserts; plain loops and explicit types (CI
// type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct BoundedOrbitTests {
    // MARK: - Fixtures

    private static let degree: Double = Double.pi / 180
    private static let k: Double = CameraGestureMap.defaultRadiansPerPoint

    /// Yaw −60° … 60°, pitch −30° … 45°, distance 2 … 20, authored (0, 10°, 6) around (0, 1, 0).
    private func limits(authoredYaw: Double = 0) throws -> OrbitLimits {
        try OrbitLimits(yaw: (-60 * Self.degree)...(60 * Self.degree), pitch: (-30 * Self.degree)...(45 * Self.degree),
                        distance: 2...20, target: Vec3(0, 1, 0), authoredYaw: authoredYaw,
                        authoredPitch: 10 * Self.degree, authoredDistance: 6)
    }

    private func outcome(_ id: String, _ phase: GestureOutcome.Phase, _ values: [Double]) -> GestureOutcome {
        GestureOutcome(gesture: id, phase: phase, values: values)
    }

    private func drag(_ phase: GestureOutcome.Phase, _ dx: Double, _ dy: Double) -> GestureOutcome {
        outcome("pan", phase, [100, 100, dx, dy])
    }

    private func pinch(_ phase: GestureOutcome.Phase, _ scale: Double) -> GestureOutcome {
        outcome("zoom", phase, [scale])
    }

    private func refusal(_ body: () throws -> Void) -> SceneControlError? {
        do {
            try body()
            return nil
        } catch let error as SceneControlError {
            return error
        } catch {
            return nil
        }
    }

    private func inside(_ orbit: BoundedOrbit) -> Bool {
        orbit.limits.yaw.contains(orbit.yaw) && orbit.limits.pitch.contains(orbit.pitch)
            && orbit.limits.distance.contains(orbit.distance)
    }

    // MARK: - Limits

    @Test func thousandFixedOutcomesStayInsideTheLimits() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        var map: CameraGestureMap = try CameraGestureMap()
        var state: UInt64 = 12_345
        var outside: Int = 0
        for i in 0..<1_000 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let large: Double = Double(Int64(bitPattern: state >> 11) % 200_001 - 100_000)
            let step: Int = i % 7
            if step == 0 {
                map.apply(drag(.began, 0, 0), kind: .drag, to: &orbit)
            } else if step == 1 {
                map.apply(drag(.changed, large, -large * 0.7), kind: .drag, to: &orbit)
            } else if step == 2 {
                map.apply(drag(.ended, -large * 1.3, large), kind: .drag, to: &orbit)
            } else if step == 3 {
                map.apply(pinch(.began, 1), kind: .pinch, to: &orbit)
            } else if step == 4 {
                let scale: Double = abs(large) / 1_000 + 0.001
                map.apply(pinch(.changed, scale), kind: .pinch, to: &orbit)
            } else if step == 5 {
                map.apply(pinch(.ended, 1 / (abs(large) + 1)), kind: .pinch, to: &orbit)
            } else if i % 21 == 6 {
                map.apply(outcome("reset", .recognized, [10, 10]), kind: .doubleTap, to: &orbit)
            }
            if !inside(orbit) { outside += 1 }
        }
        #expect(outside == 0)
    }

    @Test func longRightDragStopsAtTheYawLimit() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        var map: CameraGestureMap = try CameraGestureMap()
        map.apply(drag(.began, 0, 0), kind: .drag, to: &orbit)
        for step in 1...40 {
            map.apply(drag(.changed, Double(step) * 100, 0), kind: .drag, to: &orbit)
        }
        #expect(orbit.yaw == 60 * Self.degree)
        map.apply(drag(.ended, 4_100, 0), kind: .drag, to: &orbit)
        #expect(orbit.yaw == 60 * Self.degree)
        #expect(orbit.pitch == 10 * Self.degree)
    }

    // MARK: - Reset and Reduce Motion

    @Test func doubleTapRestoresTheAuthoredViewExactly() throws {
        let authored: OrbitLimits = try limits(authoredYaw: 0.3)
        var orbit: BoundedOrbit = BoundedOrbit(limits: authored)
        var map: CameraGestureMap = try CameraGestureMap()
        #expect(!orbit.isMoved)
        map.apply(drag(.began, 12, -7), kind: .drag, to: &orbit)
        map.apply(drag(.ended, 55, -31), kind: .drag, to: &orbit)
        map.apply(pinch(.began, 1.2), kind: .pinch, to: &orbit)
        map.apply(pinch(.ended, 1.7), kind: .pinch, to: &orbit)
        #expect(orbit.isMoved)
        map.apply(outcome("reset", .recognized, [40, 40]), kind: .doubleTap, to: &orbit)
        #expect(orbit.yaw == 0.3)
        #expect(orbit.pitch == 10 * Self.degree)
        #expect(orbit.distance == 6)
        #expect(!orbit.isMoved)
        #expect(orbit == BoundedOrbit(limits: authored))
    }

    @Test func nearerThanAuthoredIsReadFromTheDistanceAlone() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        #expect(!orbit.isNearerThanAuthored, "the authored view")
        orbit.orbit(dYaw: 0.4, dPitch: -0.2)
        #expect(orbit.isMoved && !orbit.isNearerThanAuthored, "turned at the same distance")
        orbit.setDistance(3)
        #expect(orbit.isNearerThanAuthored, "nearer")
        orbit.reset()
        #expect(!orbit.isNearerThanAuthored, "after the reset")
        orbit.setDistance(9)
        #expect(orbit.isMoved && !orbit.isNearerThanAuthored, "farther")
        // The authored distance is 6: exactly there it is not nearer, one step of the number below it is.
        orbit.setDistance((6.0).nextDown)
        #expect(orbit.isNearerThanAuthored, "one ulp nearer")
        orbit.setDistance(6)
        #expect(!orbit.isNearerThanAuthored, "back at the authored distance")
    }

    @Test func reduceMotionMakesTheResetInstant() throws {
        let orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        #expect(orbit.resetDuration(0.4, reduceMotion: true) == 0)
        #expect(orbit.resetDuration(0.4, reduceMotion: false) == 0.4)
        #expect(orbit.resetDuration(-1, reduceMotion: false) == 0)
    }

    // MARK: - Gesture deltas

    @Test func cumulativeDragAppliesOnlyTheChange() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        var map: CameraGestureMap = try CameraGestureMap()
        map.apply(drag(.began, 10, 0), kind: .drag, to: &orbit)
        map.apply(drag(.changed, 30, 0), kind: .drag, to: &orbit)
        #expect(abs(orbit.yaw - 30 * Self.k) < 1e-12)
        #expect(abs(orbit.yaw - 40 * Self.k) > 1e-3)
        #expect(orbit.pitch == 10 * Self.degree)
        // Dragging up (negative dy, screen y down) tilts up.
        map.apply(drag(.ended, 30, -20), kind: .drag, to: &orbit)
        #expect(abs(orbit.pitch - (10 * Self.degree + 20 * Self.k)) < 1e-12)
        // A new gesture starts from a translation of 0 again.
        map.apply(drag(.began, 5, 0), kind: .drag, to: &orbit)
        #expect(abs(orbit.yaw - 35 * Self.k) < 1e-12)
    }

    @Test func pinchDividesTheStartDistanceAndClamps() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        var map: CameraGestureMap = try CameraGestureMap()
        map.apply(pinch(.began, 1), kind: .pinch, to: &orbit)
        map.apply(pinch(.changed, 2), kind: .pinch, to: &orbit)
        #expect(orbit.distance == 3)
        map.apply(pinch(.changed, 100), kind: .pinch, to: &orbit)
        #expect(orbit.distance == 2)
        map.apply(pinch(.changed, 0.01), kind: .pinch, to: &orbit)
        #expect(orbit.distance == 20)
        map.apply(pinch(.ended, 1.5), kind: .pinch, to: &orbit)
        #expect(orbit.distance == 4)
    }

    @Test func ignoredInputChangesNothing() throws {
        let start: BoundedOrbit = BoundedOrbit(limits: try limits())
        var orbit: BoundedOrbit = start
        var map: CameraGestureMap = try CameraGestureMap()
        map.apply(drag(.began, 0, 0), kind: .drag, to: &orbit)
        map.apply(drag(.changed, Double.nan, 4), kind: .drag, to: &orbit)
        map.apply(drag(.changed, Double.infinity, 0), kind: .drag, to: &orbit)
        map.apply(outcome("pan", .changed, [1, 2]), kind: .drag, to: &orbit)
        map.apply(drag(.cancelled, 0, 0), kind: .drag, to: &orbit)
        map.apply(pinch(.began, 1), kind: .pinch, to: &orbit)
        map.apply(pinch(.changed, 0), kind: .pinch, to: &orbit)
        map.apply(pinch(.changed, -2), kind: .pinch, to: &orbit)
        map.apply(pinch(.changed, Double.nan), kind: .pinch, to: &orbit)
        map.apply(pinch(.changed, Double.infinity), kind: .pinch, to: &orbit)
        map.apply(pinch(.ended, 1), kind: .pinch, to: &orbit)
        map.apply(outcome("turn", .began, [0.2]), kind: .rotate, to: &orbit)
        map.apply(outcome("turn", .ended, [0.5]), kind: .rotate, to: &orbit)
        #expect(orbit == start)
        orbit.orbit(dYaw: Double.nan, dPitch: Double.infinity)
        orbit.setDistance(Double.nan)
        #expect(orbit == start)
    }

    @Test func rotateTurnsOnlyWhenOptedIn() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        let gestures: Set<CameraGesture> = [.drag, .pinch, .doubleTap, .rotate]
        var map: CameraGestureMap = try CameraGestureMap(enabled: gestures)
        map.apply(outcome("turn", .began, [0.2]), kind: .rotate, to: &orbit)
        map.apply(outcome("turn", .changed, [0.5]), kind: .rotate, to: &orbit)
        #expect(abs(orbit.yaw - 0.5) < 1e-12)
        var dragOnly: CameraGestureMap = try CameraGestureMap(enabled: [.drag])
        var other: BoundedOrbit = BoundedOrbit(limits: try limits())
        dragOnly.apply(pinch(.began, 2), kind: .pinch, to: &other)
        dragOnly.apply(outcome("reset", .recognized, [1, 1]), kind: .doubleTap, to: &other)
        #expect(other.distance == 6)
    }

    // MARK: - Camera

    @Test func cameraEqualsTheHandBuiltOrbitCamera() throws {
        var orbit: BoundedOrbit = BoundedOrbit(limits: try limits())
        orbit.orbit(dYaw: 0.4, dPitch: -0.2)
        orbit.setDistance(9)
        let expected: OrbitCamera = OrbitCamera(target: Vec3(0, 1, 0), distance: 9, yaw: 0.4,
                                                pitch: 10 * Self.degree - 0.2, fovY: Double.pi / 3)
        let camera: OrbitCamera = orbit.camera
        #expect(camera == expected)
        let ndcs: [Vec2] = [Vec2(0, 0), Vec2(0.5, -0.25), Vec2(-1, 1)]
        for ndc in ndcs {
            let a: (origin: Vec3, direction: Vec3) = camera.ray(ndc: ndc, aspect: 1.5)
            let b: (origin: Vec3, direction: Vec3) = expected.ray(ndc: ndc, aspect: 1.5)
            #expect(a.origin == b.origin)
            #expect(a.direction == b.direction)
        }
    }

    // MARK: - Refusals

    @Test func refusalsCarryTheirReasonCodes() throws {
        let d: Double = Self.degree
        let nonFinite: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: (-Double.infinity)...0, pitch: 0...0, distance: 1...2, target: Vec3(0, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 1)
        }
        #expect(nonFinite == .limits("yaw"))
        #expect(nonFinite?.reasonCode == "r3-f08.limits")
        let steepPitch: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: (-90 * d)...0, distance: 1...2, target: Vec3(0, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 1)
        }
        #expect(steepPitch == .limits("pitch"))
        let nearDistance: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: 0...0, distance: 0.001...2, target: Vec3(0, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 1)
        }
        #expect(nearDistance == .limits("distance"))
        let badTarget: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: 0...0, distance: 1...2, target: Vec3(Double.nan, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 1)
        }
        #expect(badTarget == .limits("target"))
        let badField: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: 0...0, distance: 1...2, target: Vec3(0, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 1, fovY: 0)
        }
        #expect(badField == .limits("fovY"))
        let outsideYaw: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: 0...0, distance: 1...2, target: Vec3(0, 0, 0),
                                authoredYaw: 1.5, authoredPitch: 0, authoredDistance: 1)
        }
        #expect(outsideYaw == .view("yaw"))
        #expect(outsideYaw?.reasonCode == "r3-f08.view")
        let outsideDistance: SceneControlError? = refusal {
            _ = try OrbitLimits(yaw: 0...1, pitch: 0...0, distance: 1...2, target: Vec3(0, 0, 0),
                                authoredYaw: 0, authoredPitch: 0, authoredDistance: 3)
        }
        #expect(outsideDistance == .view("distance"))
        let zeroSensitivity: SceneControlError? = refusal { _ = try CameraGestureMap(yawPerPoint: 0) }
        #expect(zeroSensitivity == .limits("yawPerPoint"))
        #expect(zeroSensitivity?.reasonCode == "r3-f08.limits")
        let negativeSensitivity: SceneControlError? = refusal { _ = try CameraGestureMap(pitchPerPoint: -1) }
        #expect(negativeSensitivity == .limits("pitchPerPoint"))
        let nanSensitivity: SceneControlError? = refusal { _ = try CameraGestureMap(yawPerPoint: Double.nan) }
        #expect(nanSensitivity == .limits("yawPerPoint"))
    }

    @Test func everyReasonCodeIsStable() {
        let errors: [SceneControlError] = [.limits("a"), .view("b"), .control("c"), .duplicate(4), .dial("e")]
        let codes: [String] = ["r3-f08.limits", "r3-f08.view", "r3-f08.control", "r3-f08.duplicate", "r3-f08.dial"]
        for index in 0..<errors.count {
            #expect(errors[index].reasonCode == codes[index])
        }
    }
}
