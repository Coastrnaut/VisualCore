// VertexMotionTests — R04-F05 T-R04F05-012 (FR-R04F05-006; SC-R04F05-004; data-model.md §Twin digest layout, the
// motions M0 … M3 and T0 … T3; contracts/shaders.md §P4): `VertexMotion.Move` and `VertexMotion.Twist` leave every
// value bit for bit at rest, return every point of a lattice in ±4 within 1e-12, turn normals as central differences
// of the moved surface do, keep heights, repeat bits for mirrored frames and refuse in the stated order. Plain loops,
// typed locals, no random source, no clock.
import Foundation
import Testing
import VisualCoreParameters
import VisualCoreShaderSource

/// The two motions of the vertex stage against their definition and their documented bounds.
@Suite struct VertexMotionTests {
    /// The coordinates of the lattice: 5 × 5 × 5 = 125 points in ±4.
    static let ticks: [Double] = [-4, -1.3, 0, 2.7, 4]
    /// The unit normals of the normal tests.
    static let normals: [SIMD3<Double>] = [
        SIMD3<Double>(0, 0, 1), SIMD3<Double>(0.6, 0, 0.8), SIMD3<Double>(0.36, 0.48, 0.8)
    ]
    /// Values that show a lost sign of zero, a rounding or a changed bit at rest.
    static let restValues: [SIMD3<Double>] = [
        SIMD3<Double>(-0.0, -0.0, -0.0), SIMD3<Double>(0, -0.0, 1), SIMD3<Double>(0.1, 0.2, 0.3),
        SIMD3<Double>(-4, 0.7, 1e-300), SIMD3<Double>(1e6, -1e-9, 3)
    ]

    /// The 125 points of the lattice. Cost: O(125).
    static func lattice() -> [SIMD3<Double>] {
        var out: [SIMD3<Double>] = []
        for x in ticks {
            for y in ticks {
                for z in ticks { out.append(SIMD3<Double>(x, y, z)) }
            }
        }
        return out
    }

    /// M0 … M3 of the data model.
    ///
    /// - Throws: `VertexMotionError` (never, the values are in range).
    static func moves() throws -> [VertexMotion.Move] {
        let second: SIMD3<Double> = SIMD3<Double>(1, 2, 2) / 3
        let third: SIMD3<Double> = SIMD3<Double>(2, -1, 2) / 3
        return [
            try VertexMotion.Move(centre: .zero, axis: SIMD3<Double>(0, 0, 1), angle: 0, growth: 1, shift: .zero),
            try VertexMotion.Move(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 0, 1), angle: 0.9,
                                  growth: 1, shift: .zero),
            try VertexMotion.Move(centre: SIMD3<Double>(0, 0.1, 0), axis: second, angle: -2.1, growth: 0.6,
                                  shift: SIMD3<Double>(0.2, -0.1, 0.3)),
            try VertexMotion.Move(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: third, angle: 3.0, growth: 1.5,
                                  shift: SIMD3<Double>(-0.3, 0.2, 0))
        ]
    }

    /// T0 … T3 of the data model.
    ///
    /// - Throws: `VertexMotionError` (never, the values are in range).
    static func twists() throws -> [VertexMotion.Twist] {
        let second: SIMD3<Double> = SIMD3<Double>(1, 2, 2) / 3
        let third: SIMD3<Double> = SIMD3<Double>(2, -1, 2) / 3
        return [
            try VertexMotion.Twist(centre: .zero, axis: SIMD3<Double>(0, 0, 1), rate: 0),
            try VertexMotion.Twist(centre: SIMD3<Double>(0.1, -0.2, 0.15), axis: SIMD3<Double>(0, 1, 0), rate: 1.5),
            try VertexMotion.Twist(centre: SIMD3<Double>(0, 0.1, 0), axis: second, rate: -3.0),
            try VertexMotion.Twist(centre: SIMD3<Double>(-0.1, 0, 0.2), axis: third, rate: 2.5)
        ]
    }

    /// The largest difference of two vectors over the three coordinates.
    static func distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let d: SIMD3<Double> = a - b
        return max(abs(d.x), max(abs(d.y), abs(d.z)))
    }

    /// The dot product of two vectors.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        let xy: Double = a.x * b.x + a.y * b.y
        return xy + a.z * b.z
    }

    /// The unit vector along a × b.
    static func unitCross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        let x: Double = a.y * b.z - a.z * b.y
        let y: Double = a.z * b.x - a.x * b.z
        let z: Double = a.x * b.y - a.y * b.x
        let v: SIMD3<Double> = SIMD3<Double>(x, y, z)
        return v / dot(v, v).squareRoot()
    }

    /// Whether two vectors have the same 192 bits (−0 differs from +0).
    static func sameBits(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Bool {
        for index in 0..<3 where a[index].bitPattern != b[index].bitPattern { return false }
        return true
    }

    /// The normal of the moved surface at `point`, by central differences with a step of 1e-5 along two tangents of the
    /// plane through `point` with unit `normal`. `place` moves a point.
    static func measuredNormal(at point: SIMD3<Double>, normal: SIMD3<Double>,
                               place: (SIMD3<Double>) -> SIMD3<Double>) -> SIMD3<Double> {
        let step: Double = 1e-5
        let helper: SIMD3<Double> = abs(normal.x) < 0.6 ? SIMD3<Double>(1, 0, 0) : SIMD3<Double>(0, 1, 0)
        let first: SIMD3<Double> = unitCross(normal, helper)
        let second: SIMD3<Double> = unitCross(normal, first)
        let along: SIMD3<Double> = place(point + first * step) - place(point - first * step)
        let across: SIMD3<Double> = place(point + second * step) - place(point - second * step)
        return unitCross(along, across)
    }

    /// The error of a refused move, or nil when it is accepted.
    static func refusal(centre: SIMD3<Double> = .zero, axis: SIMD3<Double> = SIMD3<Double>(0, 0, 1), angle: Double = 0,
                        growth: Double = 1, shift: SIMD3<Double> = .zero) -> VertexMotionError? {
        do {
            _ = try VertexMotion.Move(centre: centre, axis: axis, angle: angle, growth: growth, shift: shift)
            return nil
        } catch {
            return error
        }
    }

    /// The error of a refused twist, or nil when it is accepted.
    static func twistRefusal(centre: SIMD3<Double> = .zero, axis: SIMD3<Double> = SIMD3<Double>(0, 0, 1),
                             rate: Double = 1) -> VertexMotionError? {
        do {
            _ = try VertexMotion.Twist(centre: centre, axis: axis, rate: rate)
            return nil
        } catch {
            return error
        }
    }

    /// A move at rest returns position, original and normal bit for bit, −0 included; the default move is at rest.
    /// Without a turn the normal stays bit for bit even when the move grows and shifts.
    @Test func moveAtRestIsBitEqual() throws {
        let still: VertexMotion.Move = try VertexMotion.Move()
        let offCentre: VertexMotion.Move = try VertexMotion.Move(centre: SIMD3<Double>(0.1, -0.2, 0.15))
        let all: [VertexMotion.Move] = [try Self.moves()[0], still, offCentre]
        for move in all {
            #expect(move.isRest)
            for value in Self.restValues {
                #expect(Self.sameBits(move.position(value), value))
                #expect(Self.sameBits(move.original(value), value))
                #expect(Self.sameBits(move.normal(value), value))
            }
        }
        let grown: VertexMotion.Move = try VertexMotion.Move(growth: 2, shift: SIMD3<Double>(0, 0, 1))
        #expect(!grown.isRest)
        for value in Self.restValues { #expect(Self.sameBits(grown.normal(value), value)) }
        for move in try Self.moves().dropFirst() { #expect(!move.isRest) }
        let shifted: VertexMotion.Move = try VertexMotion.Move(shift: SIMD3<Double>(0, 0, 1e-9))
        let larger: VertexMotion.Move = try VertexMotion.Move(growth: 1.000001)
        let turned: VertexMotion.Move = try VertexMotion.Move(angle: 1e-12)
        #expect(!shifted.isRest && !larger.isRest && !turned.isRest)
    }

    /// A twist of rate 0 returns position, original and normal bit for bit, −0 included.
    @Test func twistAtRestIsBitEqual() throws {
        let offCentre: VertexMotion.Twist = try VertexMotion.Twist(centre: SIMD3<Double>(0.1, -0.2, 0.15),
                                                                   axis: SIMD3<Double>(0, 1, 0), rate: -0.0)
        let all: [VertexMotion.Twist] = [try Self.twists()[0], offCentre]
        for twist in all {
            #expect(twist.isRest)
            for value in Self.restValues {
                #expect(Self.sameBits(twist.position(value), value))
                #expect(Self.sameBits(twist.original(value), value))
                #expect(Self.sameBits(twist.normal(value, at: SIMD3<Double>(1, 2, 3)), value))
            }
        }
        for twist in try Self.twists().dropFirst() { #expect(!twist.isRest) }
    }

    /// `original` after `position` returns 125 points within 1e-12 for M0 … M3. The moved place itself is checked too
    /// (a right-handed quarter turn, then growth, then shift), because a pair wrong in the same way would return.
    @Test func moveReturns() throws {
        let points: [SIMD3<Double>] = Self.lattice()
        #expect(points.count == 125)
        var worst: Double = 0
        for move in try Self.moves() {
            var farthest: Double = 0
            for point in points {
                let moved: SIMD3<Double> = move.position(point)
                worst = max(worst, Self.distance(move.original(moved), point))
                farthest = max(farthest, Self.distance(moved, point))
            }
            #expect(move.isRest || farthest > 1)
        }
        #expect(worst <= 1e-12, "worst return error \(worst)")
        let quarter: VertexMotion.Move = try VertexMotion.Move(centre: SIMD3<Double>(1, 0, 0), angle: Double.pi / 2,
                                                               growth: 2, shift: SIMD3<Double>(0, 0, 5))
        let place: SIMD3<Double> = quarter.position(SIMD3<Double>(2, 0, 1))
        #expect(Self.distance(place, SIMD3<Double>(1, 2, 7)) <= 1e-12)
    }

    /// `original` after `position` returns 125 points within 1e-12 for T0 … T3. The twisted place itself is checked
    /// too: at height 1 a quarter turn, right-handed about the axis; at height −1 the turn the other way.
    @Test func twistReturns() throws {
        var worst: Double = 0
        for twist in try Self.twists() {
            var farthest: Double = 0
            for point in Self.lattice() {
                let moved: SIMD3<Double> = twist.position(point)
                worst = max(worst, Self.distance(twist.original(moved), point))
                farthest = max(farthest, Self.distance(moved, point))
            }
            #expect(twist.isRest || farthest > 1)
        }
        #expect(worst <= 1e-12, "worst return error \(worst)")
        let quarter: VertexMotion.Twist = try VertexMotion.Twist(centre: SIMD3<Double>(1, 0, 0),
                                                                 axis: SIMD3<Double>(0, 0, 1), rate: Double.pi / 2)
        #expect(Self.distance(quarter.position(SIMD3<Double>(2, 0, 1)), SIMD3<Double>(1, 1, 1)) <= 1e-12)
        #expect(Self.distance(quarter.position(SIMD3<Double>(2, 0, -1)), SIMD3<Double>(1, -1, -1)) <= 1e-12)
        #expect(Self.distance(quarter.position(SIMD3<Double>(2, 0, 0)), SIMD3<Double>(2, 0, 0)) <= 1e-12)
    }

    /// The normals of M0 … M3 equal those of the moved surface, measured by central differences, within 1e-6.
    @Test func moveNormalsMatchDifferences() throws {
        var worst: Double = 0
        for move in try Self.moves() {
            for point in Self.lattice() {
                for normal in Self.normals {
                    let measured: SIMD3<Double> = Self.measuredNormal(at: point, normal: normal,
                                                                      place: { move.position($0) })
                    worst = max(worst, Self.distance(measured, move.normal(normal)))
                }
            }
        }
        #expect(worst <= 1e-6, "worst normal error \(worst)")
    }

    /// The normals of T0 … T3 equal those of the twisted surface, measured by central differences, within 1e-6, and
    /// have unit length within 1e-12.
    @Test func twistNormalsMatchDifferences() throws {
        var worst: Double = 0
        var worstLength: Double = 0
        for twist in try Self.twists() {
            for point in Self.lattice() {
                for normal in Self.normals {
                    let measured: SIMD3<Double> = Self.measuredNormal(at: point, normal: normal,
                                                                      place: { twist.position($0) })
                    let got: SIMD3<Double> = twist.normal(normal, at: point)
                    worst = max(worst, Self.distance(measured, got))
                    worstLength = max(worstLength, abs(Self.dot(got, got).squareRoot() - 1))
                }
            }
        }
        #expect(worst <= 1e-6, "worst normal error \(worst)")
        #expect(worstLength <= 1e-12, "worst length error \(worstLength)")
    }

    /// A twist keeps the height of every point along its axis, and its distance from the axis, within 1e-12.
    @Test func twistKeepsTheHeight() throws {
        var worstHeight: Double = 0
        var worstRadius: Double = 0
        for twist in try Self.twists() {
            for point in Self.lattice() {
                let before: SIMD3<Double> = point - twist.centre
                let after: SIMD3<Double> = twist.position(point) - twist.centre
                let heightBefore: Double = Self.dot(twist.axis, before)
                let heightAfter: Double = Self.dot(twist.axis, after)
                worstHeight = max(worstHeight, abs(heightAfter - heightBefore))
                let outBefore: SIMD3<Double> = before - twist.axis * heightBefore
                let outAfter: SIMD3<Double> = after - twist.axis * heightAfter
                let radiusBefore: Double = Self.dot(outBefore, outBefore).squareRoot()
                let radiusAfter: Double = Self.dot(outAfter, outAfter).squareRoot()
                worstRadius = max(worstRadius, abs(radiusAfter - radiusBefore))
            }
        }
        #expect(worstHeight <= 1e-12, "worst height error \(worstHeight)")
        #expect(worstRadius <= 1e-12, "worst radius error \(worstRadius)")
    }

    /// The motions of a step from tick t to t + 1 and of the mirrored frame of its undo are equal bit for bit, and the
    /// frames of the step differ from one another.
    @Test func mirroredFramesAreBitEqual() throws {
        let length: Int = 24
        let tick: Int = 6
        let axis: SIMD3<Double> = SIMD3<Double>(1, 2, 2) / 3
        let point: SIMD3<Double> = SIMD3<Double>(1, 2, 3)
        let normal: SIMD3<Double> = SIMD3<Double>(0.36, 0.48, 0.8)
        var last: SIMD3<Double> = SIMD3<Double>(repeating: 1e9)
        for frame in 0...length {
            let forward: TickBlend = try #require(TickBlend(from: tick, to: tick + 1, frame: frame, length: length))
            let back: TickBlend = try #require(TickBlend(from: tick + 1, to: tick, frame: length - frame,
                                                         length: length))
            var moves: [VertexMotion.Move] = []
            var twists: [VertexMotion.Twist] = []
            for blend in [forward, back] {
                let share: Double = blend.progress
                moves.append(try VertexMotion.Move(centre: SIMD3<Double>(0, 0.1, 0), axis: axis, angle: 0.9 * share,
                                                   growth: 1 + 0.2 * share, shift: SIMD3<Double>(0, 0, share)))
                twists.append(try VertexMotion.Twist(centre: SIMD3<Double>(0, 0.1, 0), axis: axis, rate: 1.5 * share))
            }
            let place: SIMD3<Double> = moves[0].position(point)
            #expect(Self.sameBits(place, moves[1].position(point)))
            #expect(Self.sameBits(moves[0].normal(normal), moves[1].normal(normal)))
            #expect(Self.sameBits(moves[0].original(point), moves[1].original(point)))
            #expect(Self.sameBits(twists[0].position(point), twists[1].position(point)))
            #expect(Self.sameBits(twists[0].normal(normal, at: point), twists[1].normal(normal, at: point)))
            #expect(Self.sameBits(twists[0].original(point), twists[1].original(point)))
            #expect(!Self.sameBits(place, last))
            #expect((frame == 0) == moves[0].isRest)
            #expect((frame == 0) == twists[0].isRest)
            last = place
        }
    }

    /// An axis whose length is off by just under 1e-9 is accepted and stored with length 1; one just over is refused.
    @Test func axisIsStoredUnit() throws {
        let directions: [SIMD3<Double>] = [
            SIMD3<Double>(0, 0, 1), SIMD3<Double>(1, 2, 2) / 3, SIMD3<Double>(2, -1, 2) / 3
        ]
        for direction in directions {
            for sign in [-1.0, 1.0] {
                let near: SIMD3<Double> = direction * (1 + sign * 0.99e-9)
                let move: VertexMotion.Move = try VertexMotion.Move(axis: near, angle: 1)
                let twist: VertexMotion.Twist = try VertexMotion.Twist(centre: .zero, axis: near, rate: 1)
                for stored in [move.axis, twist.axis] {
                    #expect(abs(Self.dot(stored, stored).squareRoot() - 1) <= 4e-16)
                    #expect(Self.distance(stored, direction) <= 4e-16)
                }
                let far: SIMD3<Double> = direction * (1 + sign * 1.01e-9)
                #expect(Self.refusal(axis: far) == .axis)
                #expect(Self.twistRefusal(axis: far) == .axis)
            }
        }
    }

    /// Every bound holds its own limit and refuses the next number beyond it, NaN and infinity; of two bad values the
    /// first in the order centre, axis, angle, growth, shift (centre, axis, rate) is named.
    @Test func refusalsInOrder() throws {
        let edge: Double = 1e6
        let zero: SIMD3<Double> = .zero
        let badNumbers: [Double] = [edge.nextUp, -edge.nextUp, .infinity, -.infinity, .nan]
        for index in 0..<3 {
            for limit in [edge, -edge] {
                var inside: SIMD3<Double> = zero
                inside[index] = limit
                #expect(Self.refusal(centre: inside, shift: inside) == nil)
                #expect(Self.twistRefusal(centre: inside) == nil)
            }
            for bad in badNumbers {
                var outside: SIMD3<Double> = zero
                outside[index] = bad
                #expect(Self.refusal(centre: outside) == .centre)
                #expect(Self.refusal(shift: outside) == .shift)
                #expect(Self.twistRefusal(centre: outside) == .centre)
            }
            for bad in [Double.infinity, Double.nan] {
                var axis: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
                axis[index] = bad
                #expect(Self.refusal(axis: axis) == .axis)
                #expect(Self.twistRefusal(axis: axis) == .axis)
            }
        }
        #expect(Self.refusal(axis: zero) == .axis)
        #expect(Self.twistRefusal(axis: zero) == .axis)
        try Self.checkScalarBounds()
        try Self.checkOrder()
    }

    /// The bounds of angle, growth and rate: each limit accepted, the next number refused with the number given.
    static func checkScalarBounds() throws {
        for angle in [1e6, -1e6] { #expect(refusal(angle: angle) == nil) }
        for angle in [(1e6).nextUp, -(1e6).nextUp, .infinity] { #expect(refusal(angle: angle) == .angle(angle)) }
        for growth in [1e-3, 1e3] { #expect(refusal(growth: growth) == nil) }
        for growth in [(1e-3).nextDown, (1e3).nextUp, 0, -1, .infinity] {
            #expect(refusal(growth: growth) == .growth(growth))
        }
        for rate in [1e3, -1e3] { #expect(twistRefusal(rate: rate) == nil) }
        for rate in [(1e3).nextUp, -(1e3).nextUp, .infinity] { #expect(twistRefusal(rate: rate) == .rate(rate)) }
        guard case .angle(let angle)? = refusal(angle: .nan), angle.isNaN else {
            Issue.record("an angle that is no number is not refused as .angle")
            return
        }
        guard case .growth(let growth)? = refusal(growth: .nan), growth.isNaN else {
            Issue.record("a growth that is no number is not refused as .growth")
            return
        }
        guard case .rate(let rate)? = twistRefusal(rate: .nan), rate.isNaN else {
            Issue.record("a rate that is no number is not refused as .rate")
            return
        }
    }

    /// With two neighbouring bad values the first in the order is named.
    static func checkOrder() throws {
        let far: SIMD3<Double> = SIMD3<Double>(2e6, 0, 0)
        let long: SIMD3<Double> = SIMD3<Double>(0, 0, 2)
        #expect(refusal(centre: far, axis: long) == .centre)
        #expect(refusal(axis: long, angle: 2e6) == .axis)
        #expect(refusal(angle: 2e6, growth: 0) == .angle(2e6))
        #expect(refusal(growth: 0, shift: far) == .growth(0))
        #expect(refusal(centre: far, axis: long, angle: 2e6, growth: 0, shift: far) == .centre)
        #expect(twistRefusal(centre: far, axis: long) == .centre)
        #expect(twistRefusal(axis: long, rate: 2e3) == .axis)
        #expect(twistRefusal(centre: far, axis: long, rate: 2e3) == .centre)
    }
}
