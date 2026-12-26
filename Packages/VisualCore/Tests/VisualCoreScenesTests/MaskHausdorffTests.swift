// MaskHausdorffTests — feature R04-F03 K3 T-R04F03-007 (FR-R04F03-005, FR-R04F03-006, FR-R04F03-009,
// FR-R04F03-011; SC-R04F03-003, SC-R04F03-005, SC-R04F03-008; research N5, N10). The five 64 × 64 model fixtures
// (squared maxima 61, 0, 400, undefined, 0; IoU through `MaskComparison`; the golden hash of the model), a brute-force
// boundary-pair oracle on the fixtures and on four small asymmetric masks, a one-cell mask, cells on the mask edge,
// the two refusals (different region, different size) and one run of two 2,048 × 2,048 squares whose seconds are
// printed, not asserted. Distances are squared cell units only.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct MaskHausdorffTests {
    /// The golden K3 hash of the model (r04f03_model.py, out.txt).
    static let goldenHash = "0fc25e237c541774cc4c0cd666d37135f1283668bec993c84b9380d5c64df11f"

    /// A `width` × `height` mask over [0, width] × [0, height] whose cell (x, y) is set when `covered` holds.
    static func mask(_ width: Int, _ height: Int, _ covered: (Int, Int) -> Bool) throws -> CoverageMask {
        let empty = try CoverageMask(
            min: Vec2(0, 0), max: Vec2(Double(width), Double(height)), width: width, height: height)
        var words = empty.words
        let perRow = empty.wordsPerRow
        for y in 0..<height {
            for x in 0..<width where covered(x, y) {
                words[y * perRow + x / 64] |= UInt64(1) << UInt64(x % 64)
            }
        }
        return CoverageMask(validatedMin: empty.min, max: empty.max, width: width, height: height, words: words)
    }

    static func disc(_ x: Int, _ y: Int) -> Bool {
        let dx = 2 * x + 1 - 64, dy = 2 * y + 1 - 64
        return dx * dx + dy * dy <= 1_600
    }

    static func square(_ x: Int, _ y: Int) -> Bool { 12 <= x && x < 52 && 12 <= y && y < 52 }

    static func rect(_ x: Int, _ y: Int) -> Bool { 10 <= x && x < 54 && 20 <= y && y < 44 }

    static func spike(_ x: Int, _ y: Int) -> Bool { rect(x, y) || (x == 31 && y >= 44) }

    /// The five model fixtures, in model order.
    static func fixtures() throws -> [(name: String, a: CoverageMask, b: CoverageMask)] {
        let disc = try mask(64, 64, Self.disc)
        let square = try mask(64, 64, Self.square)
        let rect = try mask(64, 64, Self.rect)
        let spike = try mask(64, 64, Self.spike)
        let empty = try mask(64, 64) { _, _ in false }
        return [
            ("disc-square", disc, square), ("disc-disc", disc, disc), ("rect-spike", rect, spike),
            ("empty-disc", empty, disc), ("empty-empty", empty, empty),
        ]
    }

    /// The boundary cells of `m` by the definition (a covered cell with an uncovered or outside 4-neighbour).
    static func oracleBoundary(_ m: CoverageMask) -> [(Int, Int)] {
        var cells: [(Int, Int)] = []
        for y in 0..<m.height {
            for x in 0..<m.width where m[x, y] {
                if !m[x - 1, y] || !m[x + 1, y] || !m[x, y - 1] || !m[x, y + 1] { cells.append((x, y)) }
            }
        }
        return cells
    }

    /// The directed squared distance by trying every boundary pair.
    static func oracleDirected(_ from: [(Int, Int)], _ to: [(Int, Int)]) -> Int {
        var best = 0
        for p in from {
            var nearest = Int.max
            for q in to {
                let dx = p.0 - q.0, dy = p.1 - q.1
                nearest = Swift.min(nearest, dx * dx + dy * dy)
            }
            best = Swift.max(best, nearest)
        }
        return best
    }

    /// The outcome by brute force over all boundary pairs.
    static func oracle(_ a: CoverageMask, _ b: CoverageMask) -> MaskHausdorff.Outcome {
        let ba = oracleBoundary(a), bb = oracleBoundary(b)
        if ba.isEmpty && bb.isEmpty { return .distances(aToB: 0, bToA: 0) }
        if ba.isEmpty || bb.isEmpty { return .undefined }
        return .distances(aToB: oracleDirected(ba, bb), bToA: oracleDirected(bb, ba))
    }

    @Test func fixturesMatchTheModel() throws {
        let cases = try Self.fixtures()
        let outcomes: [MaskHausdorff.Outcome] = [
            .distances(aToB: 25, bToA: 61), .distances(aToB: 0, bToA: 0), .distances(aToB: 1, bToA: 400),
            .undefined, .distances(aToB: 0, bToA: 0),
        ]
        let maxima: [Int?] = [61, 0, 400, nil, 0]
        let ious: [Double] = [0.7900, 1.0, 0.9814, 0.0, 1.0]
        var bytes: [UInt8] = []
        for index in cases.indices {
            let pair = cases[index]
            let result = try MaskHausdorff(pair.a, pair.b)
            #expect(result.width == 64 && result.height == 64, "\(pair.name)")
            #expect(result.outcome == outcomes[index], "\(pair.name)")
            #expect(result.maximumSquared == maxima[index], "\(pair.name)")
            let iou = try MaskComparison(pair.a, pair.b).iou
            #expect(abs(iou - ious[index]) < 0.00005, "\(pair.name) iou \(iou)")
            #expect(result.canonicalBytes.count == 32)
            bytes += result.canonicalBytes
        }
        #expect(StableHash.sha256Hex(bytes) == Self.goldenHash)
    }

    @Test func equalIoUNeighbourhoodDifferentOutline() throws {
        // rect-spike: the masks overlap by more than 98 % yet the spike moves the outline by 20 cells.
        let cases = try Self.fixtures()
        let spike = cases[2]
        #expect(try MaskComparison(spike.a, spike.b).iou > 0.98)
        #expect(try MaskHausdorff(spike.a, spike.b).maximumSquared == 400)
    }

    @Test func fixturesMatchTheBruteForceOracle() throws {
        for pair in try Self.fixtures() {
            #expect(try MaskHausdorff(pair.a, pair.b).outcome == Self.oracle(pair.a, pair.b), "\(pair.name)")
        }
    }

    @Test func smallAsymmetricMasksMatchTheOracle() throws {
        // Four asymmetric pairs up to 32 × 32, non-square, with widths that do not fill a word and one above 64 bits.
        let first = try Self.mask(31, 17) { x, y in (x * 7 + y * 3) % 5 != 0 && x > 2 && y < 15 }
        let second = try Self.mask(31, 17) { x, y in (x - 20) * (x - 20) + (y - 4) * (y - 4) <= 30 }
        let third = try Self.mask(32, 32) { x, y in x + 2 * y < 40 && x > y / 3 }
        let fourth = try Self.mask(32, 32) { x, y in (x ^ y) & 4 == 0 || x == 31 }
        let fifth = try Self.mask(9, 23) { x, y in y > 2 * x }
        let sixth = try Self.mask(9, 23) { x, y in x == 8 && y == 0 }
        let wide = try Self.mask(70, 3) { x, _ in x == 0 || x == 69 }
        let wideOther = try Self.mask(70, 3) { x, y in x == 35 && y == 1 }
        let pairs: [(CoverageMask, CoverageMask)] = [
            (first, second), (third, fourth), (fifth, sixth), (wide, wideOther),
        ]
        for pair in pairs {
            let forward = try MaskHausdorff(pair.0, pair.1)
            let backward = try MaskHausdorff(pair.1, pair.0)
            #expect(forward.outcome == Self.oracle(pair.0, pair.1))
            #expect(backward.outcome == Self.oracle(pair.1, pair.0))
            if case let .distances(ab, ba) = forward.outcome {
                #expect(ab != ba, "the pair is asymmetric")
                #expect(backward.outcome == .distances(aToB: ba, bToA: ab))
            }
        }
    }

    @Test func boundaryFollowsTheDefinition() throws {
        let shapes: [CoverageMask] = [
            try Self.mask(64, 64, Self.disc), try Self.mask(70, 5) { x, y in x < 66 || y == 2 },
            try Self.mask(1, 1) { _, _ in true }, try Self.mask(5, 4) { _, _ in true },
        ]
        for shape in shapes {
            let boundary = MaskHausdorff.boundary(of: shape)
            #expect(boundary.min == shape.min && boundary.max == shape.max)
            #expect(boundary.width == shape.width && boundary.height == shape.height)
            let expected = Self.oracleBoundary(shape)
            #expect(boundary.count == expected.count)
            for cell in expected { #expect(boundary[cell.0, cell.1]) }
        }
    }

    @Test func oneCellMaskIsItsOwnBoundary() throws {
        let one = try Self.mask(1, 1) { _, _ in true }
        #expect(MaskHausdorff.boundary(of: one)[0, 0])
        #expect(try MaskHausdorff(one, one).outcome == .distances(aToB: 0, bToA: 0))
        let dot = try Self.mask(8, 8) { x, y in x == 1 && y == 6 }
        let other = try Self.mask(8, 8) { x, y in x == 4 && y == 2 }
        #expect(try MaskHausdorff(dot, other).outcome == .distances(aToB: 25, bToA: 25))
    }

    @Test func edgeCellsCountAsBoundary() throws {
        // A full mask has only its frame as boundary: every edge cell, no interior cell.
        let full = try Self.mask(6, 5) { _, _ in true }
        let boundary = MaskHausdorff.boundary(of: full)
        #expect(boundary.count == 2 * 6 + 2 * 5 - 4)
        #expect(boundary[0, 0] && boundary[5, 4] && boundary[3, 0] && boundary[0, 2] && !boundary[2, 2])
        // The full frame against a centre cell: the farthest corner (0, 0) to (3, 2) is 9 + 4.
        let centre = try Self.mask(6, 5) { x, y in x == 3 && y == 2 }
        #expect(try MaskHausdorff(full, centre).outcome == .distances(aToB: 13, bToA: 4))
    }

    @Test func mismatchedRegionIsRefused() throws {
        let a = try Self.mask(16, 16) { x, _ in x < 8 }
        let moved = CoverageMask(
            validatedMin: Vec2(1, 0), max: Vec2(17, 16), width: 16, height: 16, words: a.words)
        #expect(throws: ShadowError.mismatchedMasks) { try MaskHausdorff(a, moved) }
    }

    @Test func mismatchedSizeIsRefused() throws {
        let a = try Self.mask(16, 16) { x, _ in x < 8 }
        let finer = CoverageMask(
            validatedMin: a.min, max: a.max, width: 32, height: 32, words: Array(repeating: 0, count: 32))
        #expect(throws: ShadowError.mismatchedMasks) { try MaskHausdorff(a, finer) }
    }

    @Test func scaleRunAt2048() throws {
        // Two 2,048² squares [100, 1900)², the second moved 5 cells along x: both directions are 25.
        let side = 2_048
        let a = try Self.mask(side, side) { x, y in x >= 100 && x < 1_900 && y >= 100 && y < 1_900 }
        let b = try Self.mask(side, side) { x, y in x >= 105 && x < 1_905 && y >= 100 && y < 1_900 }
        let clock = ContinuousClock()
        let start = clock.now
        let result = try MaskHausdorff(a, b)
        let elapsed = clock.now - start
        #expect(result.outcome == .distances(aToB: 25, bToA: 25))
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        print("MaskHausdorff 2048x2048 seconds: \(seconds)")
    }
}
