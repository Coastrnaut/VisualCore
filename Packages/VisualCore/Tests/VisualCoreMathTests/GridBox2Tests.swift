// GridBox2Tests — feature R03-G11-01 T-R03G1101-003 (contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md, section
// "VisualCoreMath.GridBox2"; research S1).
// The shared integer box against brute force and an independent exact reference: refused bounds; a Codable round
// trip and refusal; inclusive contains and overlaps against point enumeration; meetsSegment against Liang–Barsky
// clipping with exact integer fractions, for every segment between two points of the grid −4 … 4 against six fixed
// boxes and for 500 segments within ±512 from a fixed linear congruential sequence (seed 1); corner and edge touches,
// degenerate segments, ends beyond ±2^30 and extreme coordinates. Explicit types and plain loops (CI type-check
// rule); short and fast.
import Foundation
import Testing
import VisualCoreMath

@Suite struct GridBox2Tests {
    private static let limit: Int = GridBox2.coordinateLimit

    /// The next value of the test's linear congruential sequence and a draw in 0 ..< bound from its high bits.
    private static func draw(_ state: inout UInt64, below bound: Int) -> Int {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Int((state >> 33) % UInt64(bound))
    }

    /// The six fixed boxes: a point, a vertical and a horizontal line, a box on the grid's corner edge, a centred
    /// square and a box reaching past the grid.
    private static func fixedBoxes() throws -> [GridBox2] {
        let bounds: [[Int]] = [
            [0, 0, 0, 0],
            [1, 1, -2, 3],
            [-3, 2, -1, -1],
            [2, 4, 2, 4],
            [-1, 1, -1, 1],
            [3, 6, -6, -3],
        ]
        var boxes: [GridBox2] = []
        for b in bounds {
            boxes.append(try #require(GridBox2(xLo: b[0], xHi: b[1], yLo: b[2], yHi: b[3])))
        }
        return boxes
    }

    /// True when n1 / d1 ≤ n2 / d2 for positive denominators (exact by cross multiplication).
    private static func atMost(_ n1: Int, _ d1: Int, _ n2: Int, _ d2: Int) -> Bool {
        n1 * d2 <= n2 * d1
    }

    /// Reference: Liang–Barsky clipping of the parameter t in [0, 1] of a + t · (b − a) to the box, with every bound
    /// kept as an exact fraction of positive denominator; the segment meets the box when the clipped interval is not
    /// empty.
    private static func reference(_ box: GridBox2, _ ax: Int, _ ay: Int, _ bx: Int, _ by: Int) -> Bool {
        let dx: Int = bx - ax
        let dy: Int = by - ay
        // Constraints p · t ≤ q.
        let ps: [Int] = [-dx, dx, -dy, dy]
        let qs: [Int] = [ax - box.xLo, box.xHi - ax, ay - box.yLo, box.yHi - ay]
        var lowNum: Int = 0
        var lowDen: Int = 1
        var highNum: Int = 1
        var highDen: Int = 1
        for i in 0..<4 {
            let p: Int = ps[i]
            let q: Int = qs[i]
            if p == 0 {
                if q < 0 { return false }
            } else if p < 0 {
                // t ≥ q / p = (−q) / (−p).
                if atMost(lowNum, lowDen, -q, -p) {
                    lowNum = -q
                    lowDen = -p
                }
            } else {
                // t ≤ q / p.
                if atMost(q, p, highNum, highDen) {
                    highNum = q
                    highDen = p
                }
            }
        }
        return atMost(lowNum, lowDen, highNum, highDen)
    }

    @Test func initRefusesEmptyAndOutOfRangeBounds() {
        #expect(GridBox2(xLo: 1, xHi: 0, yLo: 0, yHi: 0) == nil)
        #expect(GridBox2(xLo: 0, xHi: 0, yLo: 1, yHi: 0) == nil)
        let limit: Int = Self.limit
        #expect(GridBox2(xLo: -limit, xHi: limit, yLo: -limit, yHi: limit) != nil)
        #expect(GridBox2(xLo: -limit - 1, xHi: 0, yLo: 0, yHi: 0) == nil)
        #expect(GridBox2(xLo: 0, xHi: limit + 1, yLo: 0, yHi: 0) == nil)
        #expect(GridBox2(xLo: 0, xHi: 0, yLo: -limit - 1, yHi: 0) == nil)
        #expect(GridBox2(xLo: 0, xHi: 0, yLo: 0, yHi: limit + 1) == nil)
        #expect(GridBox2(xLo: Int.min, xHi: Int.max, yLo: 0, yHi: 0) == nil)
        let box: GridBox2? = GridBox2(xLo: -2, xHi: 3, yLo: 5, yHi: 5)
        #expect(box?.xLo == -2)
        #expect(box?.xHi == 3)
        #expect(box?.yLo == 5)
        #expect(box?.yHi == 5)
        #expect(GridBox2.coordinateLimit == 1_073_741_824)
    }

    @Test func codableRoundTripsAndRefusesBadBoxes() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        for box in boxes {
            let data: Data = try JSONEncoder().encode(box)
            let decoded: GridBox2 = try JSONDecoder().decode(GridBox2.self, from: data)
            #expect(decoded == box)
        }
        let extreme: GridBox2 = try #require(
            GridBox2(xLo: -Self.limit, xHi: Self.limit, yLo: -Self.limit, yHi: Self.limit))
        #expect(try JSONDecoder().decode(GridBox2.self, from: try JSONEncoder().encode(extreme)) == extreme)
        let refused: [String] = [
            "{\"xLo\":2,\"xHi\":1,\"yLo\":0,\"yHi\":0}",
            "{\"xLo\":0,\"xHi\":0,\"yLo\":3,\"yHi\":-3}",
            "{\"xLo\":0,\"xHi\":1073741825,\"yLo\":0,\"yHi\":0}",
            "{\"xLo\":0,\"xHi\":0,\"yLo\":-1073741825,\"yHi\":0}",
        ]
        for text in refused {
            var corrupted: Bool = false
            do {
                _ = try JSONDecoder().decode(GridBox2.self, from: Data(text.utf8))
            } catch DecodingError.dataCorrupted {
                corrupted = true
            } catch {
                corrupted = false
            }
            #expect(corrupted, "\(text)")
        }
        let missing: String = "{\"xLo\":0,\"xHi\":0,\"yLo\":0}"
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(GridBox2.self, from: Data(missing.utf8))
        }
    }

    @Test func containsIsInclusiveAgainstEnumeration() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        for box in boxes {
            var cells: Set<Int> = []
            for x in box.xLo...box.xHi {
                for y in box.yLo...box.yHi {
                    cells.insert(x * 100 + y)
                }
            }
            for x in -4...4 {
                for y in -4...4 {
                    #expect(box.contains(x: x, y: y) == cells.contains(x * 100 + y), "\(box) (\(x), \(y))")
                }
            }
        }
    }

    @Test func overlapsIsInclusiveAgainstEnumeration() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        var mismatches: Int = 0
        var first: String = ""
        for box in boxes {
            for xLo in -4...4 {
                for xHi in xLo...4 {
                    for yLo in -4...4 {
                        for yHi in yLo...4 {
                            var shared: Bool = false
                            for x in max(xLo, box.xLo)...max(xHi, box.xLo) where x <= xHi && x <= box.xHi {
                                for y in max(yLo, box.yLo)...max(yHi, box.yLo) where y <= yHi && y <= box.yHi {
                                    shared = true
                                }
                            }
                            let answer: Bool = box.overlaps(xRange: xLo...xHi, yRange: yLo...yHi)
                            if answer != shared {
                                mismatches += 1
                                if first.isEmpty { first = "\(box) x \(xLo)...\(xHi) y \(yLo)...\(yHi)" }
                            }
                        }
                    }
                }
            }
        }
        #expect(mismatches == 0, "first mismatch: \(first)")
    }

    @Test func meetsSegmentEqualsExactClippingOnTheSmallGrid() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        var mismatches: Int = 0
        var meets: Int = 0
        var first: String = ""
        for box in boxes {
            for ax in -4...4 {
                for ay in -4...4 {
                    for bx in -4...4 {
                        for by in -4...4 {
                            let answer: Bool? = box.meetsSegment(from: (x: ax, y: ay), to: (x: bx, y: by))
                            let expected: Bool = Self.reference(box, ax, ay, bx, by)
                            if answer != expected {
                                mismatches += 1
                                if first.isEmpty { first = "\(box) (\(ax), \(ay)) → (\(bx), \(by))" }
                            }
                            if expected { meets += 1 }
                        }
                    }
                }
            }
        }
        #expect(mismatches == 0, "first mismatch: \(first)")
        // Both answers occur often, so the comparison is not vacuous.
        #expect(meets > 1_000)
        #expect(meets < 6 * 6_561 - 1_000)
    }

    @Test func meetsSegmentEqualsExactClippingOnLongSegments() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        var state: UInt64 = 1
        var mismatches: Int = 0
        var randomMeets: Int = 0
        var first: String = ""
        for _ in 0..<500 {
            let ax: Int = Self.draw(&state, below: 1_025) - 512
            let ay: Int = Self.draw(&state, below: 1_025) - 512
            let bx: Int = Self.draw(&state, below: 1_025) - 512
            let by: Int = Self.draw(&state, below: 1_025) - 512
            let x1: Int = Self.draw(&state, below: 1_025) - 512
            let x2: Int = Self.draw(&state, below: 1_025) - 512
            let y1: Int = Self.draw(&state, below: 1_025) - 512
            let y2: Int = Self.draw(&state, below: 1_025) - 512
            let drawn: GridBox2 = try #require(
                GridBox2(xLo: min(x1, x2), xHi: max(x1, x2), yLo: min(y1, y2), yHi: max(y1, y2)))
            var candidates: [GridBox2] = boxes
            candidates.append(drawn)
            for box in candidates {
                let answer: Bool? = box.meetsSegment(from: (x: ax, y: ay), to: (x: bx, y: by))
                let expected: Bool = Self.reference(box, ax, ay, bx, by)
                if answer != expected {
                    mismatches += 1
                    if first.isEmpty { first = "\(box) (\(ax), \(ay)) → (\(bx), \(by))" }
                }
            }
            if Self.reference(drawn, ax, ay, bx, by) { randomMeets += 1 }
        }
        #expect(mismatches == 0, "first mismatch: \(first)")
        #expect(randomMeets > 50)
        #expect(randomMeets < 450)
    }

    @Test func cornerAndEdgeTouchesMeet() throws {
        let unit: GridBox2 = try #require(GridBox2(xLo: 0, xHi: 1, yLo: 0, yHi: 1))
        // The diagonal x + y = 2 touches only the corner (1, 1).
        #expect(unit.meetsSegment(from: (x: 2, y: 0), to: (x: 0, y: 2)) == true)
        // 3x + 2y = 6 passes outside the corner (1, 1).
        #expect(unit.meetsSegment(from: (x: 2, y: 0), to: (x: 0, y: 3)) == false)
        // Along the top edge, and ending on the right edge.
        #expect(unit.meetsSegment(from: (x: -2, y: 1), to: (x: 3, y: 1)) == true)
        #expect(unit.meetsSegment(from: (x: 3, y: 0), to: (x: 1, y: 0)) == true)
        // On the edge's line but past its end.
        #expect(unit.meetsSegment(from: (x: 3, y: 1), to: (x: 2, y: 1)) == false)
        // Crossing the box without an end inside it.
        #expect(unit.meetsSegment(from: (x: -1, y: -1), to: (x: 2, y: 3)) == true)
    }

    @Test func degenerateSegmentsAreContainment() throws {
        let boxes: [GridBox2] = try Self.fixedBoxes()
        for box in boxes {
            for x in -7...7 {
                for y in -7...7 {
                    #expect(box.meetsSegment(from: (x: x, y: y), to: (x: x, y: y)) == box.contains(x: x, y: y))
                }
            }
        }
    }

    @Test func endsBeyondTheLimitGiveNil() throws {
        let box: GridBox2 = try #require(GridBox2(xLo: 0, xHi: 1, yLo: 0, yHi: 1))
        let far: Int = Self.limit + 1
        #expect(box.meetsSegment(from: (x: far, y: 0), to: (x: 0, y: 0)) == nil)
        #expect(box.meetsSegment(from: (x: 0, y: -far), to: (x: 0, y: 0)) == nil)
        #expect(box.meetsSegment(from: (x: 0, y: 0), to: (x: -far, y: 0)) == nil)
        #expect(box.meetsSegment(from: (x: 0, y: 0), to: (x: 0, y: far)) == nil)
        #expect(box.meetsSegment(from: (x: Int.max, y: Int.min), to: (x: 0, y: 0)) == nil)
        #expect(box.meetsSegment(from: (x: Self.limit, y: 0), to: (x: -Self.limit, y: 0)) == true)
    }

    @Test func extremeCoordinatesStayExact() throws {
        let limit: Int = Self.limit
        let whole: GridBox2 = try #require(GridBox2(xLo: -limit, xHi: limit, yLo: -limit, yHi: limit))
        let topLeft: GridBox2 = try #require(GridBox2(xLo: -limit, xHi: -limit, yLo: limit, yHi: limit))
        let nearCorner: GridBox2 = try #require(GridBox2(xLo: limit - 1, xHi: limit, yLo: -limit, yHi: -limit + 1))
        let onDiagonal: GridBox2 = try #require(GridBox2(xLo: 5, xHi: 5, yLo: 5, yHi: 5))
        let ends: [[Int]] = [
            [-limit, -limit, limit, limit],
            [limit, limit, -limit, -limit],
            [-limit, limit, limit, -limit],
            [limit, -limit, -limit, limit],
            [-limit, -limit, limit, limit - 1],
        ]
        let candidates: [GridBox2] = [whole, topLeft, nearCorner, onDiagonal]
        for e in ends {
            for box in candidates {
                let answer: Bool? = box.meetsSegment(from: (x: e[0], y: e[1]), to: (x: e[2], y: e[3]))
                #expect(answer == Self.reference(box, e[0], e[1], e[2], e[3]), "\(box) \(e)")
            }
        }
        #expect(whole.meetsSegment(from: (x: -limit, y: -limit), to: (x: limit, y: limit)) == true)
        #expect(topLeft.meetsSegment(from: (x: -limit, y: -limit), to: (x: limit, y: limit)) == false)
        #expect(nearCorner.meetsSegment(from: (x: -limit, y: -limit), to: (x: limit, y: limit)) == false)
        #expect(onDiagonal.meetsSegment(from: (x: -limit, y: -limit), to: (x: limit, y: limit)) == true)
        #expect(onDiagonal.meetsSegment(from: (x: -limit, y: -limit), to: (x: limit, y: limit - 1)) == false)
    }
}
