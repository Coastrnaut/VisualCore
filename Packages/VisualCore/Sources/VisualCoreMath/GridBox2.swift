// GridBox2 — feature R03-G11-01 T-R03G1101-005 (contract
// specs/r03-g11-01-domain-rules-normalized-action-cont/contracts/sinewave-sculptor-core.md, section
// "VisualCoreMath.GridBox2"; research S1).
// An inclusive axis-aligned box of integer coordinates with point containment, range overlap and an exact test of
// whether a closed segment between two integer points meets the box. Shared and game-free (owner reuse ruling
// 2026-12-03). Coordinates are bounded by ±2³⁰, so every difference fits in 2³¹ and every product in 2⁶²; the side
// of a corner is decided by comparing two such products, never by subtracting them, so nothing can overflow. Exact
// integer arithmetic only, no floating point; standard library only (no Foundation).

/// An inclusive axis-aligned box of integer points: every (x, y) with xLo ≤ x ≤ xHi and yLo ≤ y ≤ yHi.
///
/// Every coordinate lies within ±``coordinateLimit``. Encodes as its four fields; decoding re-validates them. Every
/// member is pure and deterministic, with no floating point: the same input gives the same answer on every runtime.
public struct GridBox2: Sendable, Hashable, Codable {
    /// The largest magnitude of any coordinate the box or a segment end may have: 2³⁰, so every coordinate difference
    /// fits in 2³¹ and every cross-product term of the segment test stays within 2⁶².
    public static let coordinateLimit: Int = 1 << 30

    /// The smallest x of the box, in −coordinateLimit … xHi.
    public let xLo: Int
    /// The largest x of the box, in xLo … coordinateLimit.
    public let xHi: Int
    /// The smallest y of the box, in −coordinateLimit … yHi.
    public let yLo: Int
    /// The largest y of the box, in yLo … coordinateLimit.
    public let yHi: Int

    /// A box from its bounds; nil unless xLo ≤ xHi, yLo ≤ yHi and every value lies within ±``coordinateLimit``
    /// (the limits themselves are allowed). A box of one point or one line of points is valid. Cost: O(1).
    /// Deterministic.
    public init?(xLo: Int, xHi: Int, yLo: Int, yHi: Int) {
        guard xLo <= xHi, yLo <= yHi else { return nil }
        guard GridBox2.inLimit(xLo), GridBox2.inLimit(xHi), GridBox2.inLimit(yLo), GridBox2.inLimit(yHi)
        else { return nil }
        self.xLo = xLo
        self.xHi = xHi
        self.yLo = yLo
        self.yHi = yHi
    }

    /// True when xLo ≤ x ≤ xHi and yLo ≤ y ≤ yHi (inclusive on every side). Any `Int` is accepted. Cost: O(1).
    /// Deterministic.
    public func contains(x: Int, y: Int) -> Bool {
        x >= xLo && x <= xHi && y >= yLo && y <= yHi
    }

    /// True when the box meets the rectangle xRange × yRange, inclusive on every side (a shared edge or corner
    /// counts). Any ranges of `Int` are accepted. Cost: O(1). Deterministic.
    public func overlaps(xRange: ClosedRange<Int>, yRange: ClosedRange<Int>) -> Bool {
        xRange.lowerBound <= xHi && xRange.upperBound >= xLo && yRange.lowerBound <= yHi && yRange.upperBound >= yLo
    }

    /// True when the closed segment from `from` to `to` meets the box: the segment's bounding box overlaps the box
    /// (inclusive) and the four corners of the box do not all lie strictly on one side of the segment's line. A
    /// touch at a corner or along an edge meets. A degenerate segment (both ends equal) is point containment, since
    /// its cross products are all 0 and the bounding-box test alone decides.
    ///
    /// Range: nil when an end has a coordinate beyond ±``coordinateLimit``. Exact: each cross product
    /// dx · (cy − ay) − dy · (cx − ax) is judged by comparing its two terms, each within 2⁶², so nothing overflows.
    /// Cost: O(1), at most eight multiplications, no allocation. Deterministic.
    public func meetsSegment(from: (x: Int, y: Int), to: (x: Int, y: Int)) -> Bool? {
        guard GridBox2.inLimit(from.x), GridBox2.inLimit(from.y), GridBox2.inLimit(to.x), GridBox2.inLimit(to.y)
        else { return nil }
        let segmentX: ClosedRange<Int> = min(from.x, to.x)...max(from.x, to.x)
        let segmentY: ClosedRange<Int> = min(from.y, to.y)...max(from.y, to.y)
        guard overlaps(xRange: segmentX, yRange: segmentY) else { return false }
        let dx: Int = to.x - from.x
        let dy: Int = to.y - from.y
        let lowLeft: Int = GridBox2.side(dx: dx, dy: dy, ex: xLo - from.x, ey: yLo - from.y)
        let lowRight: Int = GridBox2.side(dx: dx, dy: dy, ex: xHi - from.x, ey: yLo - from.y)
        let highLeft: Int = GridBox2.side(dx: dx, dy: dy, ex: xLo - from.x, ey: yHi - from.y)
        let highRight: Int = GridBox2.side(dx: dx, dy: dy, ex: xHi - from.x, ey: yHi - from.y)
        let allPositive: Bool = lowLeft > 0 && lowRight > 0 && highLeft > 0 && highRight > 0
        let allNegative: Bool = lowLeft < 0 && lowRight < 0 && highLeft < 0 && highRight < 0
        return !allPositive && !allNegative
    }

    /// The sign (−1, 0 or 1) of dx · ey − dy · ex, found by comparing the two products; each argument lies within
    /// ±2³¹, so each product lies within ±2⁶² and the comparison is exact.
    private static func side(dx: Int, dy: Int, ex: Int, ey: Int) -> Int {
        let first: Int = dx * ey
        let second: Int = dy * ex
        if first > second { return 1 }
        if first < second { return -1 }
        return 0
    }

    /// True when `value` lies within ±coordinateLimit.
    private static func inLimit(_ value: Int) -> Bool {
        value >= -coordinateLimit && value <= coordinateLimit
    }

    private enum CodingKeys: String, CodingKey {
        case xLo, xHi, yLo, yHi
    }

    /// Decodes the four fields and re-validates them as ``init(xLo:xHi:yLo:yHi:)`` does, throwing
    /// `DecodingError.dataCorrupted` for a box that initializer refuses. Cost: O(1). Deterministic.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let xLo: Int = try container.decode(Int.self, forKey: .xLo)
        let xHi: Int = try container.decode(Int.self, forKey: .xHi)
        let yLo: Int = try container.decode(Int.self, forKey: .yLo)
        let yHi: Int = try container.decode(Int.self, forKey: .yHi)
        guard let box: GridBox2 = GridBox2(xLo: xLo, xHi: xHi, yLo: yLo, yHi: yHi) else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "box x \(xLo) … \(xHi), y \(yLo) … \(yHi) is empty or beyond ±2^30"))
        }
        self = box
    }

    /// Encodes the four fields `xLo`, `xHi`, `yLo` and `yHi` as integers. Cost: O(1). Deterministic.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(xLo, forKey: .xLo)
        try container.encode(xHi, forKey: .xHi)
        try container.encode(yLo, forKey: .yLo)
        try container.encode(yHi, forKey: .yHi)
    }
}
