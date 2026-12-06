// SurfaceClueMark — feature R03-G07-07 lift L1 (contracts/guide.md §VisualCoreParameters). The colour-independent
// mark of one coded element as the games draw it with `SurfaceClue`: a shared `ClueShape`, a `CluePattern` and the
// spoken name used in accessibility labels. It replaces the per-game value types `HelixClue` (Harmonic Helix),
// `ClockClue` (Ripple Clockwork) and `ArchipelagoClue` (Harmonic Archipelago), which held the same three fields, and
// lifts `ArchipelagoClueSet.patternName` as `CluePattern.spokenName`. Plain values; no clock, no random source, no
// device read.
import Foundation

/// The colour-independent mark of one coded element: a shared clue shape and pattern and the spoken name.
///
/// Range: any shape, any pattern, any name (unchecked; each game's clue set gives its own marks). Cost: O(1).
/// Deterministic: equality is field equality.
public struct SurfaceClueMark: Sendable, Equatable {
    /// The shape drawn in each cell.
    public let shape: ClueShape
    /// The fill pattern of the shape.
    public let pattern: CluePattern
    /// The spoken name used in accessibility labels (for example "circles" or "triangle, stripes").
    public let name: String

    /// A mark of the given values, stored unchanged (unchecked; a game's clue set gives its own marks).
    ///
    /// Range: any values. Cost: O(1). Deterministic.
    public init(shape: ClueShape, pattern: CluePattern, name: String) {
        self.shape = shape
        self.pattern = pattern
        self.name = name
    }
}

extension CluePattern {
    /// The spoken word of the pattern used in accessibility labels: "solid", "stripes", "dots" or "crosshatch".
    ///
    /// Range: every case. Cost: O(1). Deterministic: a fixed English word per case.
    public var spokenName: String {
        switch self {
        case .solid: "solid"
        case .stripes: "stripes"
        case .dots: "dots"
        case .crosshatch: "crosshatch"
        }
    }
}
