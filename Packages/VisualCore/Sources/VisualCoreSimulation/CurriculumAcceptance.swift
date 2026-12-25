// CurriculumAcceptance — feature R03-G08-03 (research D1). The acceptance verdict the curriculum compilers shared
// after their solver's answer, lifted from Gradient Locksmith's and Bessel Fountain's `accept`: the answer's kind,
// then the certificate, uniqueness, witness target, move band, budget, contrast and finally the replay, the first
// failure returned as a ``CurriculumRejection``. The game keeps its pre-solve checks, its solver, its witness and its
// replay; it hands over a game-free summary and a replay closure.

/// The kind of a solver's answer for one curriculum candidate.
public enum CurriculumSolveKind: String, Sendable, Equatable, CaseIterable {
    /// The solver found a witness; the later checks of the verdict apply.
    case solved
    /// The start already solves the level; rejected as "trivial".
    case trivial
    /// No setting within the work budget solves the level; rejected as "unsolvable".
    case unsolvable
    /// The solver ran out of work before an answer; rejected as "undecided".
    case undecided
}

/// A game-free summary of one solve: what the acceptance verdict needs and nothing else.
public struct CurriculumSolveSummary: Sendable, Equatable {
    /// The kind of the solver's answer; any kind but ``CurriculumSolveKind/solved`` decides the verdict alone.
    public let kind: CurriculumSolveKind
    /// Whether the witness carries a certificate; nil when the game does not check for one (the check is skipped).
    public let certified: Bool?
    /// Whether exactly one setting solves the level.
    public let unique: Bool
    /// Whether the witness's target equals the requested one; nil when the game does not compare (check skipped).
    public let targetMatches: Bool?
    /// The witness's moves, turns or steps; any `Int` (compared against the band and the budget as given).
    public let moveCount: Int
    /// Whether the witness carries a contrast (a near-miss the level teaches against).
    public let hasContrast: Bool

    /// Stores the six values as given; nothing is checked. O(1).
    public init(kind: CurriculumSolveKind, certified: Bool?, unique: Bool, targetMatches: Bool?, moveCount: Int,
                hasContrast: Bool) {
        self.kind = kind
        self.certified = certified
        self.unique = unique
        self.targetMatches = targetMatches
        self.moveCount = moveCount
        self.hasContrast = hasContrast
    }
}

/// The acceptance verdict the curriculum compilers shared (game-free; research D1).
public enum CurriculumAcceptance {
    /// The first failed check of `summary`, or nil when the candidate is accepted.
    ///
    /// Checks, in order, each returning `CurriculumRejection(reason:)` with the quoted reason: kind `trivial`
    /// ("trivial"), `unsolvable` ("unsolvable") or `undecided` ("undecided"); `certified == false` ("uncertified");
    /// `!unique` ("ambiguous"); `targetMatches == false` ("targetFails"); `moveCount` outside `moves`
    /// ("outOfBand"); `moveCount + slack > largestBudget` ("overBudget"); `!hasContrast` ("noContrast");
    /// `replays()` false ("unverified"). A nil `certified` or `targetMatches` skips its check. For a kind other than
    /// `solved` no other field is read.
    ///
    /// Deterministic: the result depends only on the arguments and the closure's answer. Cost: O(1) plus at most one
    /// `replays` call, made only when every earlier check passed.
    /// - Parameters:
    ///   - summary: The game-free summary of the solve.
    ///   - moves: The band's accepted move counts (inclusive).
    ///   - slack: The extra moves allowed beyond the witness's, added to `moveCount` for the budget check; any `Int`.
    ///   - largestBudget: The largest budget a level may carry; `moveCount + slack` must not exceed it.
    ///   - replays: Rebudgets the level and replays the witness; true when the replay solves it.
    /// - Returns: nil when every check passes, otherwise the rejection of the first failed check.
    public static func verdict(_ summary: CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int,
                               largestBudget: Int, replays: () -> Bool) -> CurriculumRejection? {
        switch summary.kind {
        case .trivial: return CurriculumRejection(reason: "trivial")
        case .unsolvable: return CurriculumRejection(reason: "unsolvable")
        case .undecided: return CurriculumRejection(reason: "undecided")
        case .solved: break
        }
        if summary.certified == false { return CurriculumRejection(reason: "uncertified") }
        if !summary.unique { return CurriculumRejection(reason: "ambiguous") }
        if summary.targetMatches == false { return CurriculumRejection(reason: "targetFails") }
        if !moves.contains(summary.moveCount) { return CurriculumRejection(reason: "outOfBand") }
        if summary.moveCount + slack > largestBudget { return CurriculumRejection(reason: "overBudget") }
        if !summary.hasContrast { return CurriculumRejection(reason: "noContrast") }
        if !replays() { return CurriculumRejection(reason: "unverified") }
        return nil
    }
}

// R03-G10-03 T-R03G1003-005 (US5; research D1; contracts/curriculum-lifts.md, analyze F1): the acceptance of a
// solver's witness, lifted from Polar Waveglass's `accept` (and the six other compilers' copies): the summary of the
// witness through ``CurriculumAcceptance/verdict(_:moves:slack:largestBudget:replays:)``, the kind alone otherwise.
extension CurriculumAcceptance {
    /// The witness when it is accepted, else the first rejection.
    ///
    /// `kind == .solved` with a witness `w`: `verdict(summary(w), moves:, slack:, largestBudget:, replays: {
    /// replays(w) })`; nil gives `.success(w)`, a rejection `.failure`. `kind == .solved` without a witness:
    /// `CurriculumRejection(reason: "unverified")` without calling `verdict`, `summary` or `replays`. Any other kind:
    /// `CurriculumRejection(reason: kind.rawValue)` ("trivial", "unsolvable" or "undecided", the reasons `verdict`
    /// gives first); `summary` and `replays` are never called.
    ///
    /// Range: as ``verdict(_:moves:slack:largestBudget:replays:)``. Deterministic: the result depends only on the
    /// arguments and the closures' answers. Cost: O(1) plus at most one `summary` call and one `replays` call, the
    /// latter made only when every earlier check of the verdict passed.
    /// - Parameters:
    ///   - witness: The solver's witness; nil when the solver gave none.
    ///   - kind: The kind of the solver's answer.
    ///   - summary: The game-free summary of the witness (its `kind` is expected to be `.solved`).
    ///   - moves: The band's accepted move counts (inclusive).
    ///   - slack: The extra moves allowed beyond the witness's; any `Int`.
    ///   - largestBudget: The largest budget a level may carry.
    ///   - replays: Rebudgets the level and replays the witness; true when the replay solves it.
    /// - Returns: The accepted witness, or the rejection.
    public static func accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind,
                                       summary: (Witness) -> CurriculumSolveSummary, moves: ClosedRange<Int>,
                                       slack: Int, largestBudget: Int,
                                       replays: (Witness) -> Bool) -> Result<Witness, CurriculumRejection> {
        guard kind == .solved else { return .failure(CurriculumRejection(reason: kind.rawValue)) }
        guard let witness else { return .failure(CurriculumRejection(reason: "unverified")) }
        let rejection: CurriculumRejection? = verdict(summary(witness), moves: moves, slack: slack,
                                                      largestBudget: largestBudget,
                                                      replays: { () -> Bool in replays(witness) })
        if let rejection { return .failure(rejection) }
        return .success(witness)
    }
}
