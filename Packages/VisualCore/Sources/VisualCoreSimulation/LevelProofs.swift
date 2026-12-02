// LevelProofs — R03-F07 T-R03F07-006 (FR-R03F07-006, 007; clarifications Q3, Q4; research D4, D5; SC-R03F07-003,
// 004). The alteration proof (each named alteration of a fair level must change its certificate's verdict or shortest
// length, and at least three must apply) and the progression proof (band order, band counts, band means compared as
// exact integer cross products, and the neighbour rule over the whole sequence).

/// A named change to a level, and optionally to its rules, that a fair level must not survive.
///
/// The change is a pure function: the same level and rules always give the same result. Applying it costs what the
/// closure costs; the standard alterations copy the solution once (O(n) in its length).
public struct LevelAlteration<Rules: PuzzleRules>: Sendable {
    /// The alteration's name, reported in ``AlterationOutcome/name`` and in ``AlterationProof/weaknesses(_:)``.
    public let name: String
    /// Turns a level and its rules into the altered level and rules, or nil when the alteration does not apply.
    public let apply: @Sendable (PuzzleLevel<Rules>, Rules) -> (level: PuzzleLevel<Rules>, rules: Rules)?

    /// An alteration of the given name and function.
    public init(name: String, apply: @escaping @Sendable (PuzzleLevel<Rules>, Rules) -> (level: PuzzleLevel<Rules>,
                                                                                      rules: Rules)?) {
        self.name = name
        self.apply = apply
    }

    /// `dropLast`: the level with its solution's last move removed (same start, uniqueness, budget and seed), rules
    /// unchanged. Nil when the solution has at most 1 move or the shortened level cannot be built. Deterministic, O(n).
    public static var dropLast: LevelAlteration {
        LevelAlteration(name: "dropLast") { (level: PuzzleLevel<Rules>, rules: Rules) in
            guard level.solution.count > 1 else { return nil }
            let solution: [Rules.Move] = Array(level.solution.dropLast())
            guard let altered = rebuilt(level, solution: solution) else { return nil }
            return (altered, rules)
        }
    }

    /// `replaceFirst`: the level with its first move replaced by the first legal move at the start
    /// (`rules.moves(in: start)` order) that differs from it, rules unchanged. Nil when the solution is empty, no
    /// other legal move exists or the altered level cannot be built. Deterministic, O(n + moves at the start).
    public static var replaceFirst: LevelAlteration {
        LevelAlteration(name: "replaceFirst") { (level: PuzzleLevel<Rules>, rules: Rules) in
            guard let first = level.solution.first else { return nil }
            let legal: [Rules.Move] = rules.moves(in: level.start)
            guard let other = legal.first(where: { (move: Rules.Move) -> Bool in move != first }) else { return nil }
            var solution: [Rules.Move] = level.solution
            solution[0] = other
            guard let altered = rebuilt(level, solution: solution) else { return nil }
            return (altered, rules)
        }
    }

    /// `level` with `solution` in place of its own; nil when ``PuzzleLevel`` refuses it.
    private static func rebuilt(_ level: PuzzleLevel<Rules>, solution: [Rules.Move]) -> PuzzleLevel<Rules>? {
        try? PuzzleLevel<Rules>(rulesID: level.rulesID, start: level.start, solution: solution,
                                uniqueness: level.uniqueness, budget: level.budget, seed: level.seed)
    }
}

/// The alteration proof of a level.
public enum AlterationProof {
    /// The fewest alterations that must apply (be broken or not broken) to a level: 3.
    public static let minimumApplicable = 3

    /// The outcome of each alteration, in the given order.
    ///
    /// An alteration that returns nil is `.notApplicable`. Otherwise it is `.broken` when
    /// `PuzzleValidator.certify(alteredLevel, rules: alteredRules)` differs from the original level's certificate in
    /// verdict or in shortest length, and `.notBroken` when both are equal. Deterministic; costs one certification of
    /// the original plus one per applicable alteration.
    public static func outcomes<R: PuzzleRules>(_ level: PuzzleLevel<R>, rules: R,
                                                alterations: [LevelAlteration<R>]) -> [AlterationOutcome] {
        let original: PuzzleCertificate = PuzzleValidator.certify(level, rules: rules)
        var results: [AlterationOutcome] = []
        for alteration in alterations {
            guard let altered = alteration.apply(level, rules) else {
                results.append(AlterationOutcome(name: alteration.name, result: .notApplicable))
                continue
            }
            let certificate: PuzzleCertificate = PuzzleValidator.certify(altered.level, rules: altered.rules)
            let broken: Bool = certificate.verdict != original.verdict || certificate.shortest != original.shortest
            results.append(AlterationOutcome(name: alteration.name, result: broken ? .broken : .notBroken))
        }
        return results
    }

    /// The weaknesses of a level's outcomes: the name of every `.notBroken` outcome in order, then `"applicable<3"`
    /// when fewer than ``minimumApplicable`` outcomes are `.broken` or `.notBroken`. Empty for a level that passes.
    /// Deterministic, O(n).
    public static func weaknesses(_ outcomes: [AlterationOutcome]) -> [String] {
        var names: [String] = []
        var applicable: Int = 0
        for outcome in outcomes {
            switch outcome.result {
            case .broken:
                applicable += 1
            case .notBroken:
                applicable += 1
                names.append(outcome.name)
            case .notApplicable:
                break
            }
        }
        if applicable < minimumApplicable {
            names.append("applicable<\(minimumApplicable)")
        }
        return names
    }
}

/// One way a sequence of levels breaks the progression proof.
public enum ProgressionIssue: Sendable, Equatable {
    /// The band holds `actual` levels where the manifest asks for `expected`.
    case bandCount(band: Int, expected: Int, actual: Int)
    /// The band's mean shortest length is below the previous band's.
    case bandBelow(band: Int)
    /// The last band's mean shortest length is not strictly above the first band's (checked with 2 or more bands).
    case flat
    /// The level at `index` breaks the neighbour rule against the level before it; `isDrop` tells a drop from a jump.
    case neighbour(index: Int, isDrop: Bool)
    /// The level at `index` has a band below the previous level's, or a band the manifest does not have.
    case bandOrder(index: Int)
}

/// The result of a progression proof: the per-band sums and counts of shortest lengths, and the issues found.
public struct ProgressionReport: Sendable, Equatable {
    /// The sum of shortest lengths per manifest band, in manifest order.
    public let bandSums: [Int]
    /// The number of levels per manifest band, in manifest order.
    public let bandCounts: [Int]
    /// The issues, in this order: band order, band counts, bands below, flat, neighbour; empty when valid.
    public let issues: [ProgressionIssue]

    /// Whether the proof found no issue.
    public var isValid: Bool { issues.isEmpty }
}

/// The progression proof of a generated sequence of levels.
public enum ProgressionProof {
    /// Checks a sequence of levels given by band index and shortest solution length.
    ///
    /// `bands[i]` is the manifest band of level i and `shortest[i]` its shortest length; pairs beyond the shorter of
    /// the two arrays are ignored. The checks, each reported as an issue:
    ///
    /// 1. order: the first level whose band is outside the manifest or below the previous level's (`.bandOrder`);
    /// 2. counts: every manifest band whose level count differs from the manifest's (`.bandCount`);
    /// 3. means: every band b ≥ 1 whose mean is below band b − 1's, compared exactly as
    ///    sum_b · count_{b−1} < sum_{b−1} · count_b (`.bandBelow`; skipped when either band is empty);
    /// 4. flat: with 2 or more non-empty end bands, the last band's mean not strictly above the first's (`.flat`);
    /// 5. neighbours: `rule.breach` over the whole sequence (`.neighbour`).
    ///
    /// Deterministic, O(levels + bands).
    public static func check(bands: [Int], shortest: [Int], manifest: LevelManifest,
                             rule: ProgressionRule = .standard) -> ProgressionReport {
        let bandTotal: Int = manifest.bands.count
        let count: Int = min(bands.count, shortest.count)
        var sums: [Int] = Array(repeating: 0, count: bandTotal)
        var counts: [Int] = Array(repeating: 0, count: bandTotal)
        var issues: [ProgressionIssue] = []

        var orderIssue: Int?
        for i in 0..<count {
            let band: Int = bands[i]
            let inManifest: Bool = band >= 0 && band < bandTotal
            if orderIssue == nil, !inManifest || (i > 0 && band < bands[i - 1]) {
                orderIssue = i
            }
            if inManifest {
                sums[band] += shortest[i]
                counts[band] += 1
            }
        }
        if let index = orderIssue {
            issues.append(.bandOrder(index: index))
        }

        for b in 0..<bandTotal where counts[b] != manifest.bands[b].count {
            issues.append(.bandCount(band: b, expected: manifest.bands[b].count, actual: counts[b]))
        }

        if bandTotal > 1 {
            for b in 1..<bandTotal where counts[b] > 0 && counts[b - 1] > 0 {
                if meanBelow(sums[b], counts[b], than: sums[b - 1], counts[b - 1]) {
                    issues.append(.bandBelow(band: b))
                }
            }
            let last: Int = bandTotal - 1
            if counts[0] > 0, counts[last] > 0, !meanBelow(sums[0], counts[0], than: sums[last], counts[last]) {
                issues.append(.flat)
            }
        }

        var difficulties: [PuzzleDifficulty] = []
        for i in 0..<count {
            difficulties.append(PuzzleDifficulty(shortest: shortest[i], explored: 0))
        }
        if let breach = rule.breach(difficulties) {
            issues.append(.neighbour(index: breach.index, isDrop: breach.isDrop))
        }
        return ProgressionReport(bandSums: sums, bandCounts: counts, issues: issues)
    }

    /// Checks a generation: its levels' bands and certified shortest lengths against its manifest, as
    /// ``check(bands:shortest:manifest:rule:)`` does. Deterministic, O(levels + bands).
    public static func check<R: PuzzleRules>(_ generation: LevelGeneration<R>,
                                             rule: ProgressionRule = .standard) -> ProgressionReport {
        var bands: [Int] = []
        var shortest: [Int] = []
        for generated in generation.levels {
            bands.append(generated.band)
            // A generated level's certificate is valid, so it always has a shortest length.
            shortest.append(generated.certificate.shortest ?? 0)
        }
        return check(bands: bands, shortest: shortest, manifest: generation.manifest, rule: rule)
    }

    /// Whether sumA / countA < sumB / countB, compared exactly as sumA · countB < sumB · countA in 128-bit-safe
    /// arithmetic (both counts positive).
    private static func meanBelow(_ sumA: Int, _ countA: Int, than sumB: Int, _ countB: Int) -> Bool {
        let left = Int64(sumA).multipliedFullWidth(by: Int64(countB))
        let right = Int64(sumB).multipliedFullWidth(by: Int64(countA))
        if left.high != right.high { return left.high < right.high }
        return left.low < right.low
    }
}
