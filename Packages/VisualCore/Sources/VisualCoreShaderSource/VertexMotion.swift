// VertexMotion.swift — CPU twins of vc/motion.glsl (feature R04-F05 T-R04F05-013; FR-R04F05-006; data-model.md §New
// types; research D8; contracts/shaders.md §P4).
//
// Two motions of a vertex stage: `Move` (turn, uniform growth, shift) and `Twist` (a turn that grows with the height
// along an axis). Both have an exact inverse for positions only, so a touch point on the drawn shape is taken back to
// the shape at rest; there is no inverse for normals. The order of operations is that of the contract, and at rest the
// input itself is returned, as in the shader. A game that uses both applies the twist first and the move second; the
// inverse is the move's `original`, then the twist's. Nothing here allocates or reads global state.
import Foundation

/// Why a vertex motion was refused.
public enum VertexMotionError: Error, Sendable, Equatable {
    /// A coordinate of the centre is not finite or beyond ±1e6.
    case centre
    /// The axis is not finite or its length differs from 1 by more than 1e-9.
    case axis
    /// The angle is not finite or beyond ±1e6.
    case angle(Double)
    /// The growth is outside 1e-3 … 1e3.
    case growth(Double)
    /// A coordinate of the shift is not finite or beyond ±1e6.
    case shift
    /// The rate is not finite or beyond ±1e3.
    case rate(Double)
}

/// The CPU twins of `vc/motion.glsl`: two motions of a vertex stage, each with an exact inverse for picking.
public enum VertexMotion {
    /// A turn about an axis, a uniform growth and a shift: p′ = c + R(p − c) · g + t.
    public struct Move: Sendable, Equatable {
        /// The fixed point of the turn and the growth.
        public let centre: SIMD3<Double>
        /// The unit axis of the turn (stored normalised).
        public let axis: SIMD3<Double>
        /// The cosine and sine of the angle, computed here once; the shader's `turn`.
        public let turn: SIMD2<Double>
        /// The uniform growth, 1e-3 … 1e3.
        public let growth: Double
        /// The shift added last.
        public let shift: SIMD3<Double>

        /// A checked move; every default is rest.
        ///
        /// Range: see `VertexMotionError`; checked in the order centre, axis, angle, growth, shift. `angle` in radians,
        /// right-handed about `axis`. Cost: O(1), one sine and one cosine. Deterministic on one platform.
        public init(centre: SIMD3<Double> = .zero, axis: SIMD3<Double> = SIMD3<Double>(0, 0, 1), angle: Double = 0,
                    growth: Double = 1, shift: SIMD3<Double> = .zero) throws(VertexMotionError) {
            guard VertexMotion.isBounded(centre) else { throw .centre }
            guard let unit: SIMD3<Double> = VertexMotion.checkedAxis(axis) else { throw .axis }
            guard abs(angle) <= 1e6 else { throw .angle(angle) }
            guard growth >= 1e-3, growth <= 1e3 else { throw .growth(growth) }
            guard VertexMotion.isBounded(shift) else { throw .shift }
            self.centre = centre
            self.axis = unit
            self.turn = SIMD2<Double>(cos(angle), sin(angle))
            self.growth = growth
            self.shift = shift
        }

        /// Whether the move leaves every point bit for bit: cosine 1, sine 0, growth 1 and no shift. Cost: O(1).
        public var isRest: Bool { turn.x == 1 && turn.y == 0 && growth == 1 && shift == .zero }

        /// The moved `point`; the input itself at rest. Cost: O(1). Deterministic.
        public func position(_ point: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return point }
            let v: SIMD3<Double> = ShadingVector.turned(point - centre, axis: axis, cosine: turn.x, sine: turn.y)
            return centre + v * growth + shift
        }

        /// The turned unit `normal`; the input itself without a turn (cosine 1, sine 0), as in the shader, which gets
        /// neither growth nor shift here. Cost: O(1). Deterministic.
        public func normal(_ normal: SIMD3<Double>) -> SIMD3<Double> {
            guard turn.x != 1 || turn.y != 0 else { return normal }
            return ShadingVector.turned(normal, axis: axis, cosine: turn.x, sine: turn.y)
        }

        /// The point that `position` moved to `moved`. Exact in form; the rounding grows with (|centre| + |shift|) ÷
        /// growth: within 1e-12 for lengths near 1, 9e-11 for growth 1e-3 and shift 1e3. There is no inverse for
        /// normals. Cost: O(1). Deterministic.
        public func original(_ moved: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return moved }
            let v: SIMD3<Double> = (moved - centre - shift) / growth
            return centre + ShadingVector.turned(v, axis: axis, cosine: turn.x, sine: -turn.y)
        }
    }

    /// A twist: each point turns about an axis by rate · its height along the axis. Heights do not change.
    public struct Twist: Sendable, Equatable {
        /// A point of the axis with height 0.
        public let centre: SIMD3<Double>
        /// The unit axis (stored normalised).
        public let axis: SIMD3<Double>
        /// Radians per unit of height, −1e3 … 1e3.
        public let rate: Double

        /// A checked twist.
        ///
        /// Range: see `VertexMotionError`; checked in the order centre, axis, rate. `rate` in radians per unit of
        /// height, right-handed about `axis`. Cost: O(1), one square root. Deterministic.
        public init(centre: SIMD3<Double>, axis: SIMD3<Double>, rate: Double) throws(VertexMotionError) {
            guard VertexMotion.isBounded(centre) else { throw .centre }
            guard let unit: SIMD3<Double> = VertexMotion.checkedAxis(axis) else { throw .axis }
            guard abs(rate) <= 1e3 else { throw .rate(rate) }
            self.centre = centre
            self.axis = unit
            self.rate = rate
        }

        /// Whether the twist leaves every point bit for bit: rate 0. Cost: O(1).
        public var isRest: Bool { rate == 0 }

        /// The twisted `point`; the input itself at rest. Cost: O(1), one sine, one cosine. Deterministic on one
        /// platform.
        public func position(_ point: SIMD3<Double>) -> SIMD3<Double> {
            isRest ? point : spun(point, rate: rate)
        }

        /// The point that `position` moved to `moved`: the same twist with the negative rate, exact in form because
        /// heights do not change; within 1e-12 for lengths near 1. There is no inverse for normals. Cost: O(1), one
        /// sine, one cosine. Deterministic on one platform.
        public func original(_ moved: SIMD3<Double>) -> SIMD3<Double> {
            isRest ? moved : spun(moved, rate: -rate)
        }

        /// The unit normal at the twisted place of `point` for the unit `normal` there; the input itself at rest.
        /// Cost: O(1), one sine, one cosine, one square root. Deterministic on one platform.
        public func normal(_ normal: SIMD3<Double>, at point: SIMD3<Double>) -> SIMD3<Double> {
            guard !isRest else { return normal }
            let q: SIMD3<Double> = point - centre
            let angle: Double = rate * ShadingVector.dot(axis, q)
            let u: SIMD3<Double> = ShadingVector.cross(axis, q) * rate
            let m: SIMD3<Double> = normal - axis * ShadingVector.dot(u, normal)
            let turned: SIMD3<Double> = ShadingVector.turned(m, axis: axis, cosine: cos(angle), sine: sin(angle))
            return ShadingVector.unit(turned) ?? normal
        }

        /// `point` turned by `rate` · its height; `rate` is the stored rate or its negative. Cost: O(1), one sine, one
        /// cosine. Deterministic on one platform.
        private func spun(_ point: SIMD3<Double>, rate: Double) -> SIMD3<Double> {
            let q: SIMD3<Double> = point - centre
            let angle: Double = rate * ShadingVector.dot(axis, q)
            return centre + ShadingVector.turned(q, axis: axis, cosine: cos(angle), sine: sin(angle))
        }
    }

    /// Whether every coordinate lies within ±1e6 (false for NaN). Cost: O(1). Deterministic.
    static func isBounded(_ v: SIMD3<Double>) -> Bool { abs(v.x) <= 1e6 && abs(v.y) <= 1e6 && abs(v.z) <= 1e6 }

    /// `axis` normalised, or nil when its length is not 1 within 1e-9 (nil for NaN). Cost: O(1), one square root.
    /// Deterministic.
    static func checkedAxis(_ axis: SIMD3<Double>) -> SIMD3<Double>? {
        let length: Double = ShadingVector.dot(axis, axis).squareRoot()
        guard abs(length - 1) <= 1e-9 else { return nil }
        return axis / length
    }
}
