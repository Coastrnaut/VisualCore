// ClueShapeWords — feature R03-G08-07 lift N1 (contracts/guide.md §N1, task T-R03G0807-003). The spoken word of each
// shared `ClueShape` ("circle" … "star"), and a `SurfaceClueMark` initialiser that composes the spoken name from the
// shape and pattern words ("<shape>, <pattern>"), so a game's clue set no longer spells the shape words itself.
// Plain values; no clock, no random source, no device read.
import Foundation

extension ClueShape {
    /// The spoken word of the shape used in accessibility labels: "circle", "square", "triangle", "diamond",
    /// "hexagon", "plus", "ring" or "star".
    ///
    /// Range: every case. Cost: O(1). Deterministic: a fixed English word per case.
    public var spokenName: String {
        switch self {
        case .circle: "circle"
        case .square: "square"
        case .triangle: "triangle"
        case .diamond: "diamond"
        case .hexagon: "hexagon"
        case .plus: "plus"
        case .ring: "ring"
        case .star: "star"
        }
    }
}

extension SurfaceClueMark {
    /// A mark whose spoken name is the shape word and the pattern word joined by ", " (for example
    /// "triangle, stripes").
    ///
    /// Range: every shape and pattern. Cost: O(1). Deterministic: equal to
    /// `SurfaceClueMark(shape:pattern:name:)` with `shape.spokenName + ", " + pattern.spokenName`.
    public init(shape: ClueShape, pattern: CluePattern) {
        self.init(shape: shape, pattern: pattern, name: shape.spokenName + ", " + pattern.spokenName)
    }
}
