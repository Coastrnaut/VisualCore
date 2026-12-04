// ProductRefutation — feature R03-G03-02 T-R03G0302-004 (FR-R03G0302-006, -007; clarifications 6–8; research D1,
// D4). A game-free depth-first search over a product of small finite domains (variables assigned in order, values
// ascending, so settings are visited in odometer order with the last variable fastest), and a refutation certificate
// that records every pruned prefix and every full setting found, with an independent checker.
//
// The checker never forms the product of the domain sizes: it keeps the next expected setting as a vector and
// advances it with carry (research D4), so every check is linear in the certificate's size times the variable count.

/// One block of a ``ProductRefutation``, in search order.
public enum RefutationEntry: Sendable, Hashable, Codable {
    /// A prefix assigning variables 0 ..< `prefix.count` (0 … the variable count) that violates constraint
    /// `constraint`; it covers every setting that starts with the prefix (the product of the remaining domain sizes).
    case deadEnd(prefix: [Int], constraint: Int)
    /// A full setting (one value per variable) that violates no constraint; it covers exactly itself.
    case solution([Int])
}

/// A certificate that a product search was exhaustive: its entries, in odometer order, tile the whole space of
/// settings. Checked by ``RefutationChecker/verify(_:violates:solves:)``. Storage is linear in the entry count; the
/// value is deterministic for a deterministic search.
public struct ProductRefutation: Sendable, Equatable, Codable {
    /// The domain size of each variable, each ≥ 1, at most ``ProductSearch/maxVariables`` variables.
    public let domainSizes: [Int]
    /// The entries in odometer order (last variable fastest, values ascending).
    public let entries: [RefutationEntry]

    /// Stores the sizes and entries as given; nothing is checked here (see ``RefutationChecker``). O(1).
    public init(domainSizes: [Int], entries: [RefutationEntry]) {
        self.domainSizes = domainSizes
        self.entries = entries
    }

    /// The settings of the `solution` entries, in entry order. O(entries); deterministic.
    public var solutions: [[Int]] {
        var result: [[Int]] = []
        for entry in entries {
            if case let .solution(setting) = entry { result.append(setting) }
        }
        return result
    }
}

/// A refusal of ``ProductSearch/run(domainSizes:budget:keepLimit:violated:onSolution:)``'s inputs.
public enum ProductSearchError: Error, Sendable, Equatable {
    /// The domain size at `index` (the first such) is below 1.
    case domain(index: Int)
    /// More than ``ProductSearch/maxVariables`` variables; the payload is the variable count.
    case variables(Int)
    /// The budget is below 1; the payload is the budget.
    case budget(Int)
    /// The keep limit is below 0; the payload is the keep limit.
    case keepLimit(Int)

    /// The stable reason code: `vc.search.domain`, `vc.search.variables`, `vc.search.budget` or
    /// `vc.search.keepLimit`.
    public var reasonCode: String {
        switch self {
        case .domain: "vc.search.domain"
        case .variables: "vc.search.variables"
        case .budget: "vc.search.budget"
        case .keepLimit: "vc.search.keepLimit"
        }
    }
}

/// What a ``ProductSearch`` run found. Deterministic for deterministic closures.
public struct ProductSearchOutcome: Sendable, Equatable {
    /// Visited nodes: the root (empty prefix) and every single assignment; 1 … the budget.
    public let work: Int
    /// False when the budget stopped the search before it covered the whole space.
    public let finished: Bool
    /// Full settings that violated nothing, saturating at 2⁶².
    public let solutionCount: Int
    /// The certificate; nil when the search did not finish or recorded more than the keep limit of entries.
    public let refutation: ProductRefutation?
}

/// A depth-first search over the product of finite domains with prefix pruning, a work budget and a refutation
/// certificate. Game-free: the caller supplies the violation test and receives each solution.
public enum ProductSearch {
    /// The most variables a search or certificate may have (64).
    public static let maxVariables = 64
    /// The saturation value of solution counts, 2⁶² (internal; tests use it with ``saturatingIncrement(_:)``).
    static let countLimit = 1 << 62

    /// Searches every setting of `domainSizes` in odometer order (variables in order, values 0 ..< size ascending).
    ///
    /// Each visited node (the root, then every single assignment) costs one unit of work; the search stops,
    /// unfinished, before the node that would exceed `budget`. At each node `violated(prefix)` is asked: a non-nil
    /// constraint records a dead end and backtracks; otherwise a full prefix records a solution, calls `onSolution`
    /// and counts it; otherwise the search descends. With zero variables the root is the single full setting `[]`.
    /// Entries are kept until there would be more than `keepLimit` of them; past that the refutation is nil but the
    /// search continues and counts.
    ///
    /// - Parameters:
    ///   - domainSizes: one size ≥ 1 per variable, at most ``maxVariables`` variables.
    ///   - budget: the most nodes to visit, ≥ 1.
    ///   - keepLimit: the most certificate entries to keep, ≥ 0.
    ///   - violated: the first violated constraint of a prefix, or nil; called once per visited node.
    ///   - onSolution: called with each full setting that violates nothing, in odometer order.
    /// - Returns: the work, whether the search finished, the saturating solution count and the certificate.
    /// - Throws: ``ProductSearchError`` for invalid inputs, checked before any node is visited.
    /// - Complexity: O(work × variables) plus the closures' cost. Deterministic for deterministic closures.
    public static func run(domainSizes: [Int], budget: Int, keepLimit: Int,
                           violated: (_ prefix: [Int]) -> Int?,
                           onSolution: (_ setting: [Int]) -> Void) throws(ProductSearchError) -> ProductSearchOutcome {
        for (index, size) in domainSizes.enumerated() where size < 1 { throw .domain(index: index) }
        guard domainSizes.count <= maxVariables else { throw .variables(domainSizes.count) }
        guard budget >= 1 else { throw .budget(budget) }
        guard keepLimit >= 0 else { throw .keepLimit(keepLimit) }

        let variableCount = domainSizes.count
        var work = 0
        var solutionCount = 0
        var entries: [RefutationEntry] = []
        var kept = true
        var prefix: [Int] = []
        prefix.reserveCapacity(variableCount)

        func keep(_ entry: RefutationEntry) {
            guard kept else { return }
            if entries.count >= keepLimit {
                kept = false
                entries = []
            } else {
                entries.append(entry)
            }
        }

        while true {
            // Visit the node `prefix`.
            if work >= budget {
                return ProductSearchOutcome(work: work, finished: false, solutionCount: solutionCount, refutation: nil)
            }
            work += 1
            var descend = false
            if let constraint = violated(prefix) {
                keep(.deadEnd(prefix: prefix, constraint: constraint))
            } else if prefix.count == variableCount {
                keep(.solution(prefix))
                onSolution(prefix)
                solutionCount = saturatingIncrement(solutionCount)
            } else {
                descend = true
            }
            // Move to the next node in depth-first order.
            if descend {
                prefix.append(0)
                continue
            }
            while let last = prefix.last, last + 1 >= domainSizes[prefix.count - 1] { prefix.removeLast() }
            if prefix.isEmpty { break }
            prefix[prefix.count - 1] += 1
        }
        let refutation = kept ? ProductRefutation(domainSizes: domainSizes, entries: entries) : nil
        return ProductSearchOutcome(work: work, finished: true, solutionCount: solutionCount, refutation: refutation)
    }

    /// `count + 1`, saturating at 2⁶² (``countLimit``). O(1).
    static func saturatingIncrement(_ count: Int) -> Int {
        count >= countLimit ? countLimit : count + 1
    }
}

/// A refusal of a ``ProductRefutation`` by ``RefutationChecker``.
public enum RefutationError: Error, Sendable, Equatable {
    /// The sizes or an entry are malformed; the payload names what (see ``RefutationChecker``).
    case size(String)
    /// Entry `entry` starts after the setting the previous entries end at: settings in between are uncovered.
    case gap(entry: Int)
    /// Entry `entry` starts before the setting the previous entries end at, or comes after full coverage.
    case overlap(entry: Int)
    /// The entries end before the last setting.
    case incomplete
    /// The judgement says dead end `entry`'s prefix does not violate its constraint.
    case notViolated(entry: Int)
    /// The judgement says solution `entry`'s setting is not solved.
    case notSolved(entry: Int)

    /// The stable reason code: `vc.refutation.size`, `.gap`, `.overlap`, `.incomplete`, `.notViolated` or
    /// `.notSolved`, each prefixed `vc.refutation.`.
    public var reasonCode: String {
        switch self {
        case .size: "vc.refutation.size"
        case .gap: "vc.refutation.gap"
        case .overlap: "vc.refutation.overlap"
        case .incomplete: "vc.refutation.incomplete"
        case .notViolated: "vc.refutation.notViolated"
        case .notSolved: "vc.refutation.notSolved"
        }
    }
}

/// Checks a ``ProductRefutation`` independently of the search that produced it.
public enum RefutationChecker {
    /// Confirms the tiling (research D4) and each entry's judgement; returns the number of solutions.
    ///
    /// The checks run in three passes, and the first failure is thrown:
    /// 1. Size: at most ``ProductSearch/maxVariables`` variables (`size("variables")`), every domain size ≥ 1
    ///    (`size("domain")`), every dead-end prefix at most the variable count long (`size("prefix")`), every
    ///    solution exactly the variable count long (`size("setting")`), every value inside its domain
    ///    (`size("value")`).
    /// 2. Tiling: each entry must start exactly at the next uncovered setting in odometer order (`gap` when it starts
    ///    later, `overlap` when earlier or after the space is covered); a dead end covers every setting with its
    ///    prefix, a solution covers itself; the entries must cover the space to its end (`incomplete`).
    /// 3. Judgements, in entry order: `violates(prefix, constraint)` must be true for each dead end (`notViolated`)
    ///    and `solves(setting)` true for each solution (`notSolved`).
    ///
    /// - Complexity: O(entries × variables) plus the closures' cost; no product of domain sizes is formed, so no
    ///   overflow. Deterministic for deterministic closures.
    public static func verify(_ refutation: ProductRefutation,
                              violates: (_ prefix: [Int], _ constraint: Int) -> Bool,
                              solves: (_ setting: [Int]) -> Bool) throws(RefutationError) -> Int {
        let sizes = refutation.domainSizes
        let count = sizes.count
        try checkSizes(refutation)

        // Tiling: `next` is the first setting not yet covered; `done` once the whole space is covered.
        var next = [Int](repeating: 0, count: count)
        var done = false
        for (i, entry) in refutation.entries.enumerated() {
            if done { throw .overlap(entry: i) }
            let values = assigned(entry)
            let length = values.count
            var order = 0
            for k in 0..<length where values[k] != next[k] {
                order = values[k] < next[k] ? -1 : 1
                break
            }
            if order == 0 {
                for k in length..<count where next[k] != 0 {
                    // The block starts at prefix + zeros, which is before `next`.
                    order = -1
                    break
                }
            }
            if order < 0 { throw .overlap(entry: i) }
            if order > 0 { throw .gap(entry: i) }
            // Advance past the block: increment at position length − 1 with carry.
            var position = length - 1
            if position < 0 { done = true; continue }
            next[position] += 1
            while next[position] == sizes[position] {
                next[position] = 0
                position -= 1
                if position < 0 { done = true; break }
                next[position] += 1
            }
        }
        if !done { throw .incomplete }

        var solutions = 0
        for (i, entry) in refutation.entries.enumerated() {
            switch entry {
            case let .deadEnd(prefix, constraint):
                if !violates(prefix, constraint) { throw .notViolated(entry: i) }
            case let .solution(setting):
                if !solves(setting) { throw .notSolved(entry: i) }
                solutions += 1
            }
        }
        return solutions
    }

    /// The values an entry assigns: a dead end's prefix or a solution's setting.
    private static func assigned(_ entry: RefutationEntry) -> [Int] {
        switch entry {
        case let .deadEnd(prefix, _): prefix
        case let .solution(setting): setting
        }
    }

    /// The size pass of ``verify(_:violates:solves:)``.
    private static func checkSizes(_ refutation: ProductRefutation) throws(RefutationError) {
        let sizes = refutation.domainSizes
        guard sizes.count <= ProductSearch.maxVariables else { throw .size("variables") }
        for size in sizes where size < 1 { throw .size("domain") }
        for entry in refutation.entries {
            let values = assigned(entry)
            switch entry {
            case .deadEnd:
                if values.count > sizes.count { throw .size("prefix") }
            case .solution:
                if values.count != sizes.count { throw .size("setting") }
            }
            for (k, value) in values.enumerated() where value < 0 || value >= sizes[k] { throw .size("value") }
        }
    }
}
