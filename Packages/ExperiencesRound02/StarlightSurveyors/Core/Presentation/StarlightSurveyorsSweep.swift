// StarlightSurveyorsSweep — feature 544 (R02-G25-04) T-R02G2504-003 (FR-R02G2504-007, 008, 012; SC-R02G2504-001;
// clarification Q2; research R7, R8, R11; data-model.md; contracts/api.md). How a ring drag and a two-finger pinch are
// read, in view points (origin top left, x right, y down). A ring drag is read around the centre P (the projection of
// O through the touch-down camera, `StarlightSurveyorsPicker.centre(viewSize:orbit:)`): the bearing of a finger point
// is atan2(−(y − P.y), x − P.x), counter-clockwise as the player sees it positive, undefined within
// ``StarlightSurveyorsSweep/deadZone`` (24) points of P. The swept angle starts at 0 at the touch-down point (or at the
// first point outside the dead zone) and adds each move's change of bearing folded into (−180°, 180°]; a move inside
// the dead zone changes nothing and the next point outside continues from its own bearing, so one gesture can exceed a
// circle. Steps = trunc(swept / 15°) toward zero, counter-clockwise +1 for every ring (research R8). Two fingers are
// decided once (research R11): a pinch when the ratio d / d₀ of their distance to its start leaves 0.8 … 1.25 while
// their mean travel is below 16 points and d₀ ≥ 10 points, else an orbit once the mean travel reaches 16 points (at
// once when d₀ < 10); a pinch's steps are trunc(ln(d / d₀) / ln 1.25) toward zero (spread +, pinch −). Pure value
// arithmetic: no time, no state outside the values. Presentation only.
import Foundation
import VisualCoreMath

/// The unwrapped angle swept around a centre by a ring drag (see the file header). A value: advance it with
/// ``advanced(to:)``.
public struct StarlightSurveyorsSweep: Sendable, Equatable {
    /// One detent of the sweep, 15° in radians (24 steps per circle).
    public static let detent: Double = 15.0 * Double.pi / 180
    /// The radius in view points around the centre inside which the bearing is undefined, 24.
    public static let deadZone: Double = 24

    /// The centre P in view points.
    public let centre: Vec2
    /// The unwrapped swept angle in radians, counter-clockwise (as seen) positive.
    public let swept: Double
    /// The bearing of the last point outside the dead zone since the last point inside it, or nil.
    let last: Double?

    /// A sweep around `centre` starting at `start`: swept 0, the start's bearing remembered (none when the start lies
    /// inside the dead zone or is not finite).
    public init(centre: Vec2, start: Vec2) {
        self.centre = centre
        swept = 0
        last = Self.bearing(start, centre: centre)
    }

    /// A sweep of the given values.
    init(centre: Vec2, swept: Double, last: Double?) {
        self.centre = centre
        self.swept = swept
        self.last = last
    }

    /// The bearing of `point` around `centre` in radians, atan2(−(y − centre.y), x − centre.x) in (−π, π]; nil
    /// inside the dead zone (closer than ``deadZone`` points) or when a value is not finite.
    public static func bearing(_ point: Vec2, centre: Vec2) -> Double? {
        let dx: Double = point.x - centre.x
        let dy: Double = point.y - centre.y
        guard dx.isFinite, dy.isFinite else { return nil }
        guard (dx * dx + dy * dy).squareRoot() >= deadZone else { return nil }
        return atan2(-dy, dx)
    }

    /// `angle` folded into (−π, π].
    static func folded(_ angle: Double) -> Double {
        var a: Double = angle
        while a > Double.pi { a -= 2 * Double.pi }
        while a <= -Double.pi { a += 2 * Double.pi }
        return a
    }

    /// This sweep after the finger moved to `point`: outside the dead zone the change of bearing since the last point
    /// (folded into (−180°, 180°]) is added, or, after a point inside the dead zone, the point's bearing starts again
    /// with nothing added; inside the dead zone nothing is added and the last bearing is forgotten. A non-finite point
    /// changes nothing.
    public func advanced(to point: Vec2) -> StarlightSurveyorsSweep {
        guard point.x.isFinite, point.y.isFinite else { return self }
        guard let now = Self.bearing(point, centre: centre) else {
            return StarlightSurveyorsSweep(centre: centre, swept: swept, last: nil)
        }
        guard let before = last else { return StarlightSurveyorsSweep(centre: centre, swept: swept, last: now) }
        return StarlightSurveyorsSweep(centre: centre, swept: swept + Self.folded(now - before), last: now)
    }

    /// The whole detents swept: trunc(``swept`` / ``detent``) toward zero (0 for a non-finite angle).
    public var steps: Int {
        let raw: Double = (swept / Self.detent).rounded(.towardZero)
        guard raw.isFinite, abs(raw) < 1e9 else { return 0 }
        return Int(raw)
    }
}

/// How two fingers are told apart and how a pinch steps the zoom (see the file header).
public enum StarlightSurveyorsPinch {
    /// What a two-finger gesture is, decided once.
    public enum Decision: Sendable, Equatable {
        /// Not yet decided.
        case undecided
        /// A pinch: zoom steps.
        case pinch
        /// An orbit of the view.
        case orbit
    }

    /// The distance ratio of one zoom step, 1.25.
    public static let factor: Double = 1.25
    /// The ratios that leave a gesture undecided, 0.8 … 1.25.
    public static let band: ClosedRange<Double> = 0.8...1.25
    /// The smallest start distance in view points a pinch can have, 10.
    public static let smallestStart: Double = 10
    /// The mean travel in view points at which an undecided gesture becomes an orbit, 16 (feature 534's drag
    /// distance).
    static let orbitTravel: Double = 16

    /// The decision for a start distance `startDistance` (d₀), a current distance `distance` (d) and a mean travel
    /// `meanTravel` of the two fingers, all in view points: ``Decision/orbit`` when d₀ < ``smallestStart``;
    /// ``Decision/pinch`` when d / d₀ lies outside ``band`` while the mean travel is below 16; ``Decision/orbit`` when
    /// the mean travel is 16 or more; otherwise ``Decision/undecided`` (also for non-finite or negative input).
    public static func decide(startDistance: Double, distance: Double, meanTravel: Double) -> Decision {
        guard startDistance.isFinite, startDistance >= 0 else { return .undecided }
        if startDistance < smallestStart { return .orbit }
        guard distance.isFinite, distance >= 0, meanTravel.isFinite, meanTravel >= 0 else { return .undecided }
        let ratio: Double = distance / startDistance
        if meanTravel < orbitTravel && !band.contains(ratio) { return .pinch }
        if meanTravel >= orbitTravel { return .orbit }
        return .undecided
    }

    /// The zoom steps of a pinch at distance ratio `ratio` (d / d₀): trunc(ln(ratio) / ln 1.25) toward zero, spread
    /// positive; 0 for a ratio that is not finite and positive.
    public static func steps(ratio: Double) -> Int {
        guard ratio.isFinite, ratio > 0 else { return 0 }
        let raw: Double = (log(ratio) / log(factor)).rounded(.towardZero)
        guard raw.isFinite, abs(raw) < 1e9 else { return 0 }
        return Int(raw)
    }
}
