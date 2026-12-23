// HalfSpaceRayTests — feature R03-G23-01 T-R03G2301-003 (contract
// specs/r03-g23-01-domain-rules-normalized-action-cont/contracts/aurora-geode-core.md §Shared; analysis A3). The shared
// lattice ray query on `HalfSpace`: slack signs and exactness near ±2⁶², the strict-inside test, first exits on a
// square (one edge, a corner tie), a 3D box vertex (three planes), parallel planes, planes facing away, the fail-closed
// ranges, and an independent brute force over the bevelled octagon (every lattice point of 0 … 6 × 0 … 6, the 8
// compass directions) that compares hand-written fractions (numerator, denominator) by cross-multiplication in `Int`.
// Plain loops and explicit types (CI rule); no wall-clock asserts.
import Testing
import VisualCoreMath

@Suite struct HalfSpaceRayTests {
    // MARK: - Helpers

    private func plane(_ a: Int32, _ b: Int32, _ c: Int32, _ d: Int64) throws -> HalfSpace {
        try HalfSpace(a: a, b: b, c: c, d: d)
    }

    private func point(_ x: Int, _ y: Int, _ z: Int = 0) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The square 0 ≤ x, y ≤ `side` as four planes: 0 E (x ≤ side), 1 N (y ≤ side), 2 W (−x ≤ 0), 3 S (−y ≤ 0).
    private func square(_ side: Int64) throws -> [HalfSpace] {
        [try plane(1, 0, 0, side), try plane(0, 1, 0, side), try plane(-1, 0, 0, 0), try plane(0, -1, 0, 0)]
    }

    // MARK: - slack(at:)

    @Test func slackSignsAroundAPlane() throws {
        let east: HalfSpace = try plane(1, 0, 0, 5)
        let inside: Int128 = east.slack(at: point(3, 0))
        let on: Int128 = east.slack(at: point(5, 0))
        let outside: Int128 = east.slack(at: point(7, 0))
        #expect(inside == 2)
        #expect(on == 0)
        #expect(outside == -2)
        let diagonal: HalfSpace = try plane(1, 1, 1, 3)
        let onDiagonal: Int128 = diagonal.slack(at: point(1, 1, 1))
        #expect(onDiagonal == 0)
    }

    @Test func slackIsExactNearTwoToTheSixtySecond() throws {
        let big: Int = 1 << 62
        let east: HalfSpace = try plane(1, 0, 0, 5)
        let far: Int128 = east.slack(at: point(big, 0))
        let farExpected: Int128 = 5 - (Int128(1) << 62)
        #expect(far == farExpected)
        let steep: HalfSpace = try plane(32_768, 32_768, 32_768, 1 << 30)
        let corner: Int128 = steep.slack(at: point(big, big, big))
        let cornerExpected: Int128 = (Int128(1) << 30) - 3 * (Int128(1) << 77)
        #expect(corner == cornerExpected)
        let negative: Int128 = steep.slack(at: point(-big, -big, -big))
        let negativeExpected: Int128 = (Int128(1) << 30) + 3 * (Int128(1) << 77)
        #expect(negative == negativeExpected)
        let extreme: Int128 = east.slack(at: point(Int.min, 0))
        let extremeExpected: Int128 = 5 + (Int128(1) << 63)
        #expect(extreme == extremeExpected)
    }

    // MARK: - isStrictlyInside

    @Test func strictlyInsideOnlyOffTheEdges() throws {
        let planes: [HalfSpace] = try square(2)
        #expect(HalfSpace.isStrictlyInside(point(1, 1), planes: planes))
        let boundary: [GridPoint] = [point(2, 1), point(1, 2), point(0, 1), point(1, 0), point(0, 0), point(2, 2)]
        for p in boundary {
            #expect(!HalfSpace.isStrictlyInside(p, planes: planes))
        }
        let outside: [GridPoint] = [point(3, 1), point(1, 3), point(-1, 1), point(1, -1)]
        for p in outside {
            #expect(!HalfSpace.isStrictlyInside(p, planes: planes))
        }
        #expect(HalfSpace.isStrictlyInside(point(1, 1), planes: []))
        #expect(HalfSpace.isStrictlyInside(point(-7, 9, 3), planes: []))
    }

    @Test func strictlyInsideFailsClosedBeyondThePointLimit() throws {
        let wide: HalfSpace = try plane(1, 0, 0, 1 << 30)
        let limit: Int = HalfSpace.rayPointLimit
        let beyond: GridPoint = point(-(limit + 1), 0)
        #expect(wide.slack(at: beyond) > 0)
        #expect(!HalfSpace.isStrictlyInside(beyond, planes: [wide]))
        #expect(HalfSpace.isStrictlyInside(point(-limit, 0), planes: [wide]))
    }

    // MARK: - firstExits

    @Test func squareEdgeAndCorner() throws {
        let planes: [HalfSpace] = try square(4)
        let east: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(1, 0), planes: planes)
        #expect(east == [0])
        let corner: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(1, 1), planes: planes)
        #expect(corner == [0, 1])
        let north: [Int] = HalfSpace.firstExits(from: point(1, 2), along: point(1, 1), planes: planes)
        #expect(north == [1])
        let southWest: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(-1, -1), planes: planes)
        #expect(southWest == [2, 3])
    }

    @Test func boxVertexMeetsThreePlanes() throws {
        let box: [HalfSpace] = [
            try plane(-1, 0, 0, 0), try plane(1, 0, 0, 4), try plane(0, -1, 0, 0),
            try plane(0, 1, 0, 4), try plane(0, 0, -1, 0), try plane(0, 0, 1, 4)
        ]
        let vertex: [Int] = HalfSpace.firstExits(from: point(2, 2, 2), along: point(1, 1, 1), planes: box)
        #expect(vertex == [1, 3, 5])
        let opposite: [Int] = HalfSpace.firstExits(from: point(2, 2, 2), along: point(-1, -1, -1), planes: box)
        #expect(opposite == [0, 2, 4])
    }

    @Test func parallelPlanesListOnlyTheNearer() throws {
        let far: HalfSpace = try plane(1, 0, 0, 5)
        let near: HalfSpace = try plane(1, 0, 0, 3)
        let exits: [Int] = HalfSpace.firstExits(from: point(0, 0), along: point(1, 0), planes: [far, near])
        #expect(exits == [1])
        let scaled: HalfSpace = try plane(2, 0, 0, 6)
        let tie: [Int] = HalfSpace.firstExits(from: point(0, 0), along: point(1, 0), planes: [near, far, scaled])
        #expect(tie == [0, 2])
    }

    @Test func planesFacingAwayAreNeverListed() throws {
        let planes: [HalfSpace] = try square(4)
        let directions: [GridPoint] = [
            point(1, 0), point(1, 1), point(0, 1), point(-1, 1),
            point(-1, 0), point(-1, -1), point(0, -1), point(1, -1)
        ]
        for direction in directions {
            let exits: [Int] = HalfSpace.firstExits(from: point(1, 3), along: direction, planes: planes)
            #expect(!exits.isEmpty)
            for index in exits {
                let p: HalfSpace = planes[index]
                let rate: Int = Int(p.a) * direction.x + Int(p.b) * direction.y + Int(p.c) * direction.z
                #expect(rate > 0)
            }
        }
        let away: [HalfSpace] = [try plane(-1, 0, 0, 0), try plane(0, -1, 0, 0), try plane(0, 1, 0, 4)]
        let none: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(1, 0), planes: away)
        #expect(none.isEmpty)
        let empty: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(1, 0), planes: [])
        #expect(empty.isEmpty)
    }

    @Test func zeroDirectionAndOutOfRangeGiveNothing() throws {
        let planes: [HalfSpace] = try square(4)
        let zero: [Int] = HalfSpace.firstExits(from: point(2, 2), along: point(0, 0), planes: planes)
        #expect(zero.isEmpty)
        let pointLimit: Int = HalfSpace.rayPointLimit
        let directionLimit: Int = HalfSpace.rayDirectionLimit
        let wide: HalfSpace = try plane(1, 0, 0, 1 << 30)
        let atLimit: [Int] = HalfSpace.firstExits(from: point(pointLimit, 0), along: point(-1, 0), planes: planes)
        #expect(atLimit == [2])
        let farPoints: [GridPoint] = [
            point(pointLimit + 1, 0), point(0, -(pointLimit + 1)), point(0, 0, pointLimit + 1), point(Int.min, 0)
        ]
        for far in farPoints {
            let exits: [Int] = HalfSpace.firstExits(from: far, along: point(1, 0), planes: [wide])
            #expect(exits.isEmpty)
        }
        let fast: [Int] = HalfSpace.firstExits(from: point(0, 0), along: point(directionLimit, 0), planes: [wide])
        #expect(fast == [0])
        let farDirections: [GridPoint] = [
            point(directionLimit + 1, 0), point(1, -(directionLimit + 1)), point(1, 0, directionLimit + 1)
        ]
        for direction in farDirections {
            let exits: [Int] = HalfSpace.firstExits(from: point(0, 0), along: direction, planes: [wide])
            #expect(exits.isEmpty)
        }
    }

    // MARK: - Brute force against the bevelled octagon

    /// The octagon's planes as literal (a, b, d) triples in this order: x ≤ 6, y ≤ 6, −x ≤ 0, −y ≤ 0, x + y ≤ 10,
    /// −x + y ≤ 4, −x − y ≤ −2, x − y ≤ 4.
    private static let octagon: [(Int, Int, Int)] = [
        (1, 0, 6), (0, 1, 6), (-1, 0, 0), (0, -1, 0), (1, 1, 10), (-1, 1, 4), (-1, -1, -2), (1, -1, 4)
    ]

    /// The 8 compass directions, written out.
    private static let compass: [(Int, Int)] = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]

    /// The first exits by hand: each facing plane's t as the fraction (slack, n·v) with n·v > 0, the least kept by
    /// cross-multiplication in `Int`, every tie listed in ascending order.
    private static func expectedExits(x: Int, y: Int, dx: Int, dy: Int) -> [Int] {
        var result: [Int] = []
        var bestNumerator: Int = 0
        var bestDenominator: Int = 1
        var index: Int = 0
        while index < octagon.count {
            let (a, b, d): (Int, Int, Int) = octagon[index]
            let denominator: Int = a * dx + b * dy
            if denominator > 0 {
                let numerator: Int = d - (a * x + b * y)
                if result.isEmpty {
                    result = [index]
                    bestNumerator = numerator
                    bestDenominator = denominator
                } else {
                    let left: Int = numerator * bestDenominator
                    let right: Int = bestNumerator * denominator
                    if left < right {
                        result = [index]
                        bestNumerator = numerator
                        bestDenominator = denominator
                    } else if left == right {
                        result.append(index)
                    }
                }
            }
            index += 1
        }
        return result
    }

    @Test func octagonBruteForce() throws {
        var planes: [HalfSpace] = []
        for (a, b, d) in Self.octagon {
            planes.append(try plane(Int32(a), Int32(b), 0, Int64(d)))
        }
        var checked: Int = 0
        var corners: Int = 0
        for y in 0...6 {
            for x in 0...6 {
                for (dx, dy) in Self.compass {
                    let expected: [Int] = Self.expectedExits(x: x, y: y, dx: dx, dy: dy)
                    let actual: [Int] = HalfSpace.firstExits(from: point(x, y), along: point(dx, dy), planes: planes)
                    #expect(actual == expected, "(\(x), \(y)) along (\(dx), \(dy))")
                    #expect(!actual.isEmpty)
                    if actual.count > 1 { corners += 1 }
                    checked += 1
                }
            }
        }
        #expect(checked == 392)
        #expect(corners > 0)
    }
}
