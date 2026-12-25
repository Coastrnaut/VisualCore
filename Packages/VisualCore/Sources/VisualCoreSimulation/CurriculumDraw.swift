// CurriculumDraw — feature R03-G09-03 T-R03G0903-005 (US5; research D1; contracts/curriculum-draw.md). The game-free
// draw steps the curriculum compilers shared, lifted from Phase Prism's compiler: a start drawn around a hidden target
// on domain-index vectors (one shift per variable, wrapped cyclically, skipped when it equals the target, already
// solves or lies at a distance outside the band), and the first competing solution of a refutation certificate.
//
// The caller's closures hold every game type, so the draw knows nothing of levels, settings or rules. The random calls
// and the skip order are exactly those of Phase Prism's former `drawStart`, so a game that forwards to it keeps its
// compiled curriculum byte for byte.

/// The game-free draw steps the curriculum compilers shared (research D1): a start drawn around a hidden target on
/// domain-index vectors, and the first competing solution of a refutation certificate.
public enum CurriculumDraw {
    /// The first of at most `tries` draws around `target` that differs from it, does not solve and lies at a distance
    /// within `moves`; nil when no try gives one or an input is refused.
    ///
    /// Input checks come before any random call and refuse with nil, leaving `random` unchanged: `target`, `sizes` and
    /// `halfWidths` of unequal lengths; a size below 1; a half width below 0; a target index outside `0 ..< size`;
    /// `tries` below 1. Each try draws, for every variable `i` in order, `shift = random.int((-halfWidths[i]) ...
    /// halfWidths[i])` and takes the index `((target[i] + shift) % sizes[i] + sizes[i]) % sizes[i]`. Then, in this
    /// order: a draw equal to `target` is skipped; a draw for which `solves` is true is skipped; a draw whose
    /// `distance` is nil or outside `moves` is skipped; otherwise the draw is returned.
    ///
    /// Range: any vectors passing the checks with sizes and half widths below `Int.max / 4` (the index arithmetic
    /// cannot overflow); an empty vector is valid and gives nil after `tries` tries without a random call (every draw
    /// equals the target). `moves` any range; `tries` any `Int` (below 1 refused).
    /// Deterministic: the same arguments, closure answers and generator state give the same result and leave the same
    /// generator state. Cost: at most `tries · sizes.count` calls of `SeededRandom.int` (each rejection-sampled), at
    /// most `tries` calls of each closure; `solves` is never called for a draw equal to the target and `distance`
    /// only for a draw that passed both skips.
    /// - Parameters:
    ///   - target: The hidden target as domain indices, one per variable.
    ///   - sizes: The domain size of each variable (at least 1).
    ///   - halfWidths: The largest shift away from the target of each variable (at least 0; 0 keeps the index but
    ///     still draws).
    ///   - moves: The accepted distances between a draw and the target (inclusive).
    ///   - tries: The number of draws before giving up (at least 1).
    ///   - random: The generator every shift is drawn from; advanced by the draws made.
    ///   - distance: The game's own distance from a draw to the target; nil when the game refuses the draw.
    ///   - solves: The game's judgement of whether a draw already solves the level.
    /// - Returns: The first accepted draw as domain indices, or nil.
    public static func start(target: [Int], sizes: [Int], halfWidths: [Int], moves: ClosedRange<Int>,
                             tries: Int, random: inout SeededRandom, distance: ([Int]) -> Int?,
                             solves: ([Int]) -> Bool) -> [Int]? {
        guard sizes.count == target.count, halfWidths.count == target.count, tries >= 1 else { return nil }
        for index in 0..<target.count {
            guard sizes[index] >= 1, halfWidths[index] >= 0 else { return nil }
            guard target[index] >= 0, target[index] < sizes[index] else { return nil }
        }
        for _ in 0..<tries {
            var draw: [Int] = target
            for index in 0..<target.count {
                let size: Int = sizes[index]
                let half: Int = halfWidths[index]
                let shift: Int = random.int((-half)...half)
                draw[index] = ((target[index] + shift) % size + size) % size
            }
            guard draw != target else { continue }
            guard !solves(draw) else { continue }
            guard let steps = distance(draw), moves.contains(steps) else { continue }
            return draw
        }
        return nil
    }

    /// The first of `solutions`, in the given order, that differs from `goal`; nil when there is none.
    ///
    /// Range: any vectors; no length check (a vector of another length differs from `goal` and is returned, for the
    /// caller to convert and refuse). Deterministic. Cost: O(solutions · length).
    /// - Parameters:
    ///   - goal: The intended solution as domain indices.
    ///   - solutions: The solutions of a refutation certificate in its entry order.
    /// - Returns: The first solution other than `goal`, or nil when every solution equals it or there is none.
    public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]? {
        for solution in solutions where solution != goal {
            return solution
        }
        return nil
    }
}

// R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md): the domain vector of a setting, lifted
// from Polar Waveglass's `domainVector` (and Bessel Fountain's and Phase Prism's copies). The game reads its values
// in variable order and passes the domains; the vector is the position of each value in its domain.
extension CurriculumDraw {
    /// `domains[i].firstIndex(of: values[i])` for every `i`, in order; nil when the counts differ or any value is not
    /// in its domain.
    ///
    /// Range: any vectors; empty `values` and `domains` give `[]`; a value listed twice in its domain gives its first
    /// position. Deterministic. Cost: O(total size of `domains`).
    /// - Parameters:
    ///   - values: The setting's value of each variable, in variable order.
    ///   - domains: The domain (ordered options) of each variable, in the same order.
    /// - Returns: The domain-index vector, or nil.
    public static func indices(values: [Int], domains: [[Int]]) -> [Int]? {
        guard values.count == domains.count else { return nil }
        var vector: [Int] = []
        vector.reserveCapacity(values.count)
        for variable in 0..<values.count {
            guard let index = domains[variable].firstIndex(of: values[variable]) else { return nil }
            vector.append(index)
        }
        return vector
    }
}
