// GridPointLatticeTests — feature R03-G17-01 T-R03G1701-004 (contract
// specs/r03-g17-01-domain-rules-normalized-action-cont/contracts/photon-orchard-core.md, section "VisualCoreMath").
// The lattice step and box test against plain evaluation written here (literal offset triples, a plain box test):
// every point of −1 … 5 cubed along every axis (2,058 steps), the three overflow edges (nil) and their reverses (not
// nil), every point of −1 … 5 cubed in every size of 0 … 5 cubed (74,088 box tests, false for every size with a side
// ≤ 0), and 100 seeded walks of 20 steps in a 5 × 5 × 5 box (linear congruential sequence, seed 1). Expected values
// never come from LatticeAxis, stepped(along:) or isInside(size:). Explicit types and plain loops (CI type-check rule).
import Testing
import VisualCoreMath

@Suite struct GridPointLatticeTests {
    /// The unit offsets in raw-value order (+x, +y, +z, −x, −y, −z), written literally.
    private static let offsets: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]

    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// The axis of raw value `raw`, which the caller keeps in 0 … 5.
    private static func axis(_ raw: Int) throws -> LatticeAxis {
        try #require(LatticeAxis(rawValue: raw))
    }

    /// Plain box test: 0 ≤ p[i] < s[i] on every coordinate.
    private static func plainInside(_ point: [Int], _ size: [Int]) -> Bool {
        for index in 0..<3 where point[index] < 0 || point[index] >= size[index] {
            return false
        }
        return true
    }

    /// The point as a literal triple.
    private static func triple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    @Test func stepAddsTheUnitForEverySmallPointAndAxis() throws {
        var cases: Int = 0
        for raw in 0..<6 {
            let axis: LatticeAxis = try Self.axis(raw)
            let offset: [Int] = Self.offsets[raw]
            for x in -1...5 {
                for y in -1...5 {
                    for z in -1...5 {
                        let point: GridPoint = GridPoint(x: x, y: y, z: z)
                        let expected: [Int] = [x + offset[0], y + offset[1], z + offset[2]]
                        let next: GridPoint = try #require(point.stepped(along: axis), "(\(x),\(y),\(z)) axis \(raw)")
                        #expect(Self.triple(next) == expected, "(\(x),\(y),\(z)) axis \(raw)")
                        cases += 1
                    }
                }
            }
        }
        #expect(cases == 2_058)
    }

    @Test func stepIsNilOnOverflowAndNotTheOtherWay() throws {
        let maxX: GridPoint = GridPoint(x: Int.max, y: 0, z: 0)
        #expect(maxX.stepped(along: .plusX) == nil)
        let backX: GridPoint = try #require(maxX.stepped(along: .minusX))
        #expect(Self.triple(backX) == [Int.max - 1, 0, 0])

        let minY: GridPoint = GridPoint(x: 0, y: Int.min, z: 0)
        #expect(minY.stepped(along: .minusY) == nil)
        let backY: GridPoint = try #require(minY.stepped(along: .plusY))
        #expect(Self.triple(backY) == [0, Int.min + 1, 0])

        let maxZ: GridPoint = GridPoint(x: 0, y: 0, z: Int.max)
        #expect(maxZ.stepped(along: .plusZ) == nil)
        let backZ: GridPoint = try #require(maxZ.stepped(along: .minusZ))
        #expect(Self.triple(backZ) == [0, 0, Int.max - 1])

        let minX: GridPoint = GridPoint(x: Int.min, y: Int.max, z: Int.min)
        #expect(minX.stepped(along: .minusX) == nil)
        #expect(minX.stepped(along: .plusY) == nil)
        #expect(minX.stepped(along: .minusZ) == nil)
        #expect(minX.stepped(along: .plusX) != nil)
    }

    @Test func insideMatchesThePlainBoxTestForEverySmallPointAndSize() throws {
        var cases: Int = 0
        var mismatches: Int = 0
        var first: String = ""
        for sx in 0...5 {
            for sy in 0...5 {
                for sz in 0...5 {
                    let size: GridPoint = GridPoint(x: sx, y: sy, z: sz)
                    let sizeList: [Int] = [sx, sy, sz]
                    let empty: Bool = sx <= 0 || sy <= 0 || sz <= 0
                    for x in -1...5 {
                        for y in -1...5 {
                            for z in -1...5 {
                                let actual: Bool = GridPoint(x: x, y: y, z: z).isInside(size: size)
                                let expected: Bool = Self.plainInside([x, y, z], sizeList)
                                if actual != expected || (empty && actual) {
                                    mismatches += 1
                                    if first.isEmpty { first = "(\(x),\(y),\(z)) in (\(sx),\(sy),\(sz))" }
                                }
                                cases += 1
                            }
                        }
                    }
                }
            }
        }
        #expect(cases == 74_088)
        #expect(mismatches == 0, "first mismatch \(first)")
    }

    @Test func nonPositiveSidesAreAlwaysOutside() {
        let origin: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        let sizes: [[Int]] = [[0, 5, 5], [5, 0, 5], [5, 5, 0], [-1, 5, 5], [5, -3, 5], [5, 5, Int.min], [0, 0, 0]]
        for size in sizes {
            let box: GridPoint = GridPoint(x: size[0], y: size[1], z: size[2])
            #expect(!origin.isInside(size: box), "size \(size)")
        }
        #expect(origin.isInside(size: GridPoint(x: 1, y: 1, z: 1)))
        let far: GridPoint = GridPoint(x: Int.max - 1, y: 0, z: 0)
        #expect(far.isInside(size: GridPoint(x: Int.max, y: 1, z: 1)))
    }

    @Test func seededWalksAgreeWithThePlainEvaluation() throws {
        var state: UInt64 = 1
        let box: GridPoint = GridPoint(x: 5, y: 5, z: 5)
        let boxList: [Int] = [5, 5, 5]
        var steps: Int = 0
        var stayed: Int = 0
        for walk in 0..<100 {
            var plain: [Int] = [Self.draw(&state, below: 5), Self.draw(&state, below: 5), Self.draw(&state, below: 5)]
            var point: GridPoint = GridPoint(x: plain[0], y: plain[1], z: plain[2])
            for step in 0..<20 {
                let raw: Int = Self.draw(&state, below: 6)
                let offset: [Int] = Self.offsets[raw]
                let plainNext: [Int] = [plain[0] + offset[0], plain[1] + offset[1], plain[2] + offset[2]]
                let axis: LatticeAxis = try Self.axis(raw)
                let next: GridPoint = try #require(point.stepped(along: axis), "walk \(walk) step \(step)")
                #expect(Self.triple(next) == plainNext, "walk \(walk) step \(step)")
                let inside: Bool = Self.plainInside(plainNext, boxList)
                #expect(next.isInside(size: box) == inside, "walk \(walk) step \(step)")
                if inside {
                    plain = plainNext
                    point = next
                } else {
                    stayed += 1
                }
                #expect(Self.triple(point) == plain, "walk \(walk) step \(step)")
                steps += 1
            }
        }
        #expect(steps == 2_000)
        #expect(stayed > 0)
        #expect(stayed < 2_000)
    }
}
