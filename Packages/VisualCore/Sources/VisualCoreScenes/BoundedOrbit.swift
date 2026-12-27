// BoundedOrbit.swift — feature R03-F08 T-R03F08-004 (FR-R03F08-001 to FR-R03F08-003, FR-R03F08-011;
// SC-R03F08-001; clarification 1; research D1, D2; contract
// specs/r03-f08-touch-control-camera-and-accessibil/contracts/controls-api.md). A camera orbit held inside declared
// yaw, pitch and distance ranges with an authored view and a reset, plus the map from the arbiter's cumulative
// gesture outcomes to camera changes: the map keeps the last drag translation, the last rotation angle and the pinch
// start distance per gesture id and applies only the change since the previous outcome. The camera itself is the
// existing `OrbitCamera`, so drawing and rays reuse it. Pure, deterministic `Double` arithmetic; no clock, no inertia.
import VisualCoreMath
import VisualCoreSimulation

/// Why a scene control request was refused; each case has a stable `r3-f08.*` reason code.
///
/// Range: the payload names the offending field (or the duplicate id). Cost: O(1). Deterministic.
public enum SceneControlError: Error, Sendable, Equatable {
    /// An orbit range, the target, the field of view or a gesture sensitivity is invalid (`r3-f08.limits`).
    case limits(String)
    /// The authored view lies outside its ranges or is not finite (`r3-f08.view`).
    case view(String)
    /// An object control or the control list is invalid: negative id, empty label, empty action name, more than
    /// ``SceneControls/maxControls`` controls (`r3-f08.control`).
    case control(String)
    /// The id appears in more than one control, reported at its second occurrence (`r3-f08.duplicate`).
    case duplicate(Int)
    /// A dial index lies outside the step range, or the dial's history depth is invalid (`r3-f08.dial`).
    case dial(String)

    /// The stable reason code, `r3-f08.<case>`. Cost: O(1). Deterministic.
    public var reasonCode: String {
        switch self {
        case .limits: "r3-f08.limits"
        case .view: "r3-f08.view"
        case .control: "r3-f08.control"
        case .duplicate: "r3-f08.duplicate"
        case .dial: "r3-f08.dial"
        }
    }
}

/// The declared ranges, target, authored view and field of view of a bounded orbit.
///
/// Range: every value finite; yaw any finite range; pitch inside ±``OrbitCamera/pitchLimit`` (89°); distance inside
/// ``OrbitCamera/distanceRange`` (0.01 … 1,000,000); the authored yaw, pitch and distance inside their ranges; `fovY`
/// in (0, π). A range with min > max cannot be built (`ClosedRange` traps), so it never reaches the checks.
/// Cost: O(1). Deterministic.
public struct OrbitLimits: Sendable, Equatable {
    /// Allowed yaw in radians around +y.
    public let yaw: ClosedRange<Double>
    /// Allowed pitch in radians, inside ±89°.
    public let pitch: ClosedRange<Double>
    /// Allowed eye-to-target distance, inside 0.01 … 1,000,000.
    public let distance: ClosedRange<Double>
    /// The world point the camera looks at and orbits around.
    public let target: Vec3
    /// The authored yaw, inside ``yaw``.
    public let authoredYaw: Double
    /// The authored pitch, inside ``pitch``.
    public let authoredPitch: Double
    /// The authored distance, inside ``distance``.
    public let authoredDistance: Double
    /// The vertical field of view in radians, in (0, π).
    public let fovY: Double

    /// Validated limits.
    ///
    /// Checks run in this order: yaw, pitch, distance (finite bounds, then pitch inside ±89° and distance inside
    /// 0.01 … 1,000,000), target, field of view, then the authored yaw, pitch and distance. Cost: O(1).
    /// Deterministic.
    /// - Throws: ``SceneControlError/limits(_:)`` with `"yaw"`, `"pitch"`, `"distance"`, `"target"` or `"fovY"`;
    ///   ``SceneControlError/view(_:)`` with `"yaw"`, `"pitch"` or `"distance"` for an authored value that is not
    ///   finite or lies outside its range.
    public init(yaw: ClosedRange<Double>, pitch: ClosedRange<Double>, distance: ClosedRange<Double>, target: Vec3,
                authoredYaw: Double, authoredPitch: Double, authoredDistance: Double,
                fovY: Double = .pi / 3) throws(SceneControlError) {
        guard Self.isFinite(yaw) else { throw .limits("yaw") }
        guard Self.isFinite(pitch), pitch.lowerBound >= -OrbitCamera.pitchLimit,
              pitch.upperBound <= OrbitCamera.pitchLimit else { throw .limits("pitch") }
        guard Self.isFinite(distance), distance.lowerBound >= OrbitCamera.distanceRange.lowerBound,
              distance.upperBound <= OrbitCamera.distanceRange.upperBound else { throw .limits("distance") }
        guard target.isFinite else { throw .limits("target") }
        guard fovY.isFinite, fovY > 0, fovY < .pi else { throw .limits("fovY") }
        guard authoredYaw.isFinite, yaw.contains(authoredYaw) else { throw .view("yaw") }
        guard authoredPitch.isFinite, pitch.contains(authoredPitch) else { throw .view("pitch") }
        guard authoredDistance.isFinite, distance.contains(authoredDistance) else { throw .view("distance") }
        self.yaw = yaw
        self.pitch = pitch
        self.distance = distance
        self.target = target
        self.authoredYaw = authoredYaw
        self.authoredPitch = authoredPitch
        self.authoredDistance = authoredDistance
        self.fovY = fovY
    }

    /// True when both bounds are finite.
    private static func isFinite(_ range: ClosedRange<Double>) -> Bool {
        range.lowerBound.isFinite && range.upperBound.isFinite
    }
}

/// A camera orbit that stays inside its ``OrbitLimits`` after every operation and remembers the authored view.
///
/// Range: yaw, pitch and distance always inside the limits. Cost: O(1) per operation. Deterministic: equal inputs give
/// bit-identical views.
public struct BoundedOrbit: Sendable, Equatable {
    /// The declared ranges and authored view.
    public let limits: OrbitLimits
    /// The current yaw in radians, inside ``OrbitLimits/yaw``.
    public private(set) var yaw: Double
    /// The current pitch in radians, inside ``OrbitLimits/pitch``.
    public private(set) var pitch: Double
    /// The current distance, inside ``OrbitLimits/distance``.
    public private(set) var distance: Double

    /// True when yaw, pitch or distance differs (exactly) from the authored view; drives the "Reset view" action.
    /// Cost: O(1). Deterministic.
    public var isMoved: Bool {
        yaw != limits.authoredYaw || pitch != limits.authoredPitch || distance != limits.authoredDistance
    }

    /// True when the distance is (exactly) below the authored one, whatever yaw and pitch are; false at the authored
    /// view and after ``reset()``. A nearer eye sees every change of the scene larger, so a scene whose pace is judged
    /// at the authored distance can ask here. Range: Bool. Cost: O(1). Deterministic.
    public var isNearerThanAuthored: Bool { distance < limits.authoredDistance }

    /// An orbit at the authored view. Cost: O(1). Deterministic.
    public init(limits: OrbitLimits) {
        self.limits = limits
        self.yaw = limits.authoredYaw
        self.pitch = limits.authoredPitch
        self.distance = limits.authoredDistance
    }

    /// Adds yaw and pitch deltas in radians, then clamps each to its range; a non-finite delta leaves its angle
    /// unchanged (the other still applies). Range: any `Double`. Cost: O(1). Deterministic.
    public mutating func orbit(dYaw: Double, dPitch: Double) {
        if dYaw.isFinite { yaw = Self.clamp(yaw + dYaw, limits.yaw) }
        if dPitch.isFinite { pitch = Self.clamp(pitch + dPitch, limits.pitch) }
    }

    /// Sets the distance, clamped to its range; a non-finite value is ignored. Range: any `Double`. Cost: O(1).
    /// Deterministic.
    public mutating func setDistance(_ distance: Double) {
        guard distance.isFinite else { return }
        self.distance = Self.clamp(distance, limits.distance)
    }

    /// Returns exactly to the authored view, so ``isMoved`` becomes false. Cost: O(1). Deterministic.
    public mutating func reset() {
        yaw = limits.authoredYaw
        pitch = limits.authoredPitch
        distance = limits.authoredDistance
    }

    /// The duration of the reset transition: 0 under Reduce Motion, otherwise `declared` (negative or non-finite
    /// → 0), through `transitionDuration(_:reduceMotion:)`. Range: seconds ≥ 0. Cost: O(1). Deterministic.
    public func resetDuration(_ declared: Double, reduceMotion: Bool) -> Double {
        transitionDuration(declared, reduceMotion: reduceMotion)
    }

    /// The `OrbitCamera` for drawing and rays: the limits' target and field of view with the current yaw, pitch and
    /// distance (near and far keep the `OrbitCamera` defaults). Cost: O(1). Deterministic.
    public var camera: OrbitCamera {
        OrbitCamera(target: limits.target, distance: distance, yaw: yaw, pitch: pitch, fovY: limits.fovY)
    }

    /// `value` limited to `range`.
    private static func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        min(max(value, range.lowerBound), range.upperBound)
    }
}

/// The camera gestures a scene can opt into.
///
/// Range: four cases. Cost: O(1). Deterministic.
public enum CameraGesture: String, Sendable, CaseIterable {
    /// One-finger drag → yaw and pitch.
    case drag
    /// Two-finger pinch → distance.
    case pinch
    /// Double tap → reset to the authored view.
    case doubleTap
    /// Two-finger rotation → yaw (opt-in only).
    case rotate
}

/// Turns the arbiter's cumulative gesture outcomes into camera changes (clarification 1).
///
/// Per gesture id the map keeps the last drag translation, the last rotation angle and the pinch start distance.
/// A drag `[x, y, dx, dy]` applies yaw += Δdx · ``yawPerPoint`` and pitch −= Δdy · ``pitchPerPoint`` for the change
/// since the previous outcome (`began` counts from a translation of 0, so no motion is lost); a pinch `[scale]` sets
/// distance = start distance / scale (the start is the distance at `began`); a double tap (`recognized`, or `ended`)
/// resets; a rotation `[angle]` adds Δangle to yaw when ``CameraGesture/rotate`` is enabled. `ended` and `cancelled`
/// forget the gesture's state. Disabled gestures, non-finite values, too few values and a pinch scale ≤ 0 are ignored.
///
/// Range: sensitivities finite and > 0. Cost: O(1) per outcome (one dictionary lookup). Deterministic: no clock, no
/// inertia.
public struct CameraGestureMap: Sendable, Equatable {
    /// The default sensitivity, π/600 radians per point: a 600-point drag turns 180°.
    public static let defaultRadiansPerPoint: Double = .pi / 600
    /// Yaw radians per point of horizontal drag, finite and > 0.
    public let yawPerPoint: Double
    /// Pitch radians per point of vertical drag, finite and > 0 (dragging up tilts up).
    public let pitchPerPoint: Double
    /// The gestures the scene opted into.
    public let enabled: Set<CameraGesture>

    /// The state one gesture id keeps between outcomes.
    private struct Track: Sendable, Equatable {
        /// The last applied drag translation.
        var lastX: Double = 0
        /// The last applied drag translation.
        var lastY: Double = 0
        /// The last applied rotation angle.
        var lastAngle: Double = 0
        /// The orbit distance when the pinch began.
        var startDistance: Double
    }

    /// Per-gesture-id state, removed at `ended` and `cancelled`.
    private var tracks: [String: Track] = [:]

    /// A map with the given sensitivities and enabled gestures.
    ///
    /// Range: sensitivities finite and > 0. Cost: O(1). Deterministic.
    /// - Throws: ``SceneControlError/limits(_:)`` with `"yawPerPoint"` or `"pitchPerPoint"`.
    public init(yawPerPoint: Double = defaultRadiansPerPoint, pitchPerPoint: Double = defaultRadiansPerPoint,
                enabled: Set<CameraGesture> = [.drag, .pinch, .doubleTap]) throws(SceneControlError) {
        guard yawPerPoint.isFinite, yawPerPoint > 0 else { throw .limits("yawPerPoint") }
        guard pitchPerPoint.isFinite, pitchPerPoint > 0 else { throw .limits("pitchPerPoint") }
        self.yawPerPoint = yawPerPoint
        self.pitchPerPoint = pitchPerPoint
        self.enabled = enabled
    }

    /// Maps gesture ids to kinds; the map keeps per-gesture start state.
    ///
    /// Applies one outcome of the gesture `kind` to `orbit` (see the type's rules). A `changed` or `ended` without a
    /// preceding `began` starts from a translation and angle of 0 and from the current distance. Range: any outcome.
    /// Cost: O(1). Deterministic.
    public mutating func apply(_ outcome: GestureOutcome, kind: CameraGesture, to orbit: inout BoundedOrbit) {
        guard enabled.contains(kind) else { return }
        let id: String = outcome.gesture
        switch kind {
        case .doubleTap:
            if outcome.phase == .recognized || outcome.phase == .ended { orbit.reset() }
            return
        case .drag, .pinch, .rotate:
            break
        }
        switch outcome.phase {
        case .cancelled:
            tracks[id] = nil
            return
        case .recognized:
            return
        case .began:
            tracks[id] = Track(startDistance: orbit.distance)
        case .changed, .ended:
            if tracks[id] == nil { tracks[id] = Track(startDistance: orbit.distance) }
        }
        guard var track = tracks[id] else { return }
        switch kind {
        case .drag:
            if outcome.values.count >= 4 {
                let dx: Double = outcome.values[2], dy: Double = outcome.values[3]
                if dx.isFinite, dy.isFinite {
                    orbit.orbit(dYaw: (dx - track.lastX) * yawPerPoint, dPitch: -(dy - track.lastY) * pitchPerPoint)
                    track.lastX = dx
                    track.lastY = dy
                }
            }
        case .pinch:
            if let scale = outcome.values.first, scale.isFinite, scale > 0 {
                orbit.setDistance(track.startDistance / scale)
            }
        case .rotate:
            if let angle = outcome.values.first, angle.isFinite {
                orbit.orbit(dYaw: angle - track.lastAngle, dPitch: 0)
                track.lastAngle = angle
            }
        case .doubleTap:
            break
        }
        tracks[id] = outcome.phase == .ended ? nil : track
    }
}
