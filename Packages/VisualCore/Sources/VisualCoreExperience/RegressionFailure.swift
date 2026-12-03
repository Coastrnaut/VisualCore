// RegressionFailure — feature R03-G02-09 T-R03G0209-003 (agent A) (FR-R03G0209-003, 012; data-model.md
// §RegressionFailure; contract specs/r03-g02-09-unit-integration-simulator-and-shad/contracts/regression.md). The
// named failure of a game's curriculum regression, lifted from Harmonic Helix so every puzzle game reports its
// regression the same way: one failure per item and part, printed "level <level> <part>", sorted by level then part.
// Fixed strings only; no clock, no random source.

/// One regression failure: the item that failed and the part of the check that failed.
///
/// `level` is a catalog level id (for example "hh-037") or "catalog" for a check of the whole curriculum; `part` is
/// one of "witness", "budget", "fewest", "target" or "digest", and a game may add parts of its own. Ordering: by
/// `level`, then `part` (plain string order, so "catalog" comes before level ids such as "hh-001" or "rc-001").
/// Cost: O(1) to create. Deterministic: equal inputs give equal failures.
public struct RegressionFailure: Sendable, Equatable, Comparable {
    /// The catalog id of the level, or "catalog" for the curriculum-wide check.
    public let level: String
    /// The failed part, for example "witness", "budget", "fewest", "target" or "digest".
    public let part: String

    /// A failure of `part` for `level`; values are not checked. Cost: O(1).
    public init(level: String, part: String) {
        self.level = level
        self.part = part
    }

    /// The name printed by the regression: "level <level> <part>", for example "level hh-037 budget".
    /// Cost: O(length). Deterministic.
    public var text: String {
        "level " + level + " " + part
    }

    /// Whether `lhs` sorts before `rhs`: by level, then by part (plain string order). Cost: O(length).
    public static func < (lhs: RegressionFailure, rhs: RegressionFailure) -> Bool {
        if lhs.level != rhs.level { return lhs.level < rhs.level }
        return lhs.part < rhs.part
    }
}
