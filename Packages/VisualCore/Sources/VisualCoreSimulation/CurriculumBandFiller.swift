// CurriculumBandFiller — feature R03-G03-03 T-R03G0303-003 (FR-R03G0303-012; clarification 5; research D1). The
// game-free band-filling loop of a procedural curriculum, lifted from Ripple Clockwork's compiler: each generated
// position of a band gets a level seed from its global index, each attempt a generator from the level seed and the
// attempt number, and the first accepted candidate ends the attempts. Rejections are tallied per level and summed per
// band; accepted keys and fingerprints join the seen set; the band's candidates are sorted by (order, fingerprint).
// Feature R03-G14-03 T-R03G1403-007 (FR-R03G1403-012; research D5) exposes one position of that loop as `fillOne`,
// returning the accepted candidate with its attempt index and its own counts, and `fill` now calls it per position
// with unchanged results, errors, counts and order.
//
// The caller's closure holds every game type, so the loop knows nothing of levels, witnesses or rules.

/// One accepted candidate of a generated curriculum level, with the values the filler sorts and deduplicates by.
public struct CurriculumCandidate<Value: Sendable>: Sendable {
    /// The caller's accepted value (a recipe and its witness, for example); stored as given.
    public let value: Value
    /// The first sort value (a move or turn count); any `Int`, smaller sorts first.
    public let order: Int
    /// The second sort value, compared as a `String` (code-unit order); joins the seen set when accepted.
    public let fingerprint: String
    /// The geometry key of the candidate; joins the seen set when accepted.
    public let key: String

    /// Stores the four values as given; nothing is checked. O(1).
    public init(value: Value, order: Int, fingerprint: String, key: String) {
        self.value = value
        self.order = order
        self.fingerprint = fingerprint
        self.key = key
    }
}

/// The refusal of one attempt by the caller's closure; `reason` is the tally key (any string, counted verbatim).
public struct CurriculumRejection: Error, Sendable, Equatable {
    /// The reason the attempt was refused; equal reasons are counted together.
    public let reason: String

    /// Stores the reason as given. O(1).
    public init(reason: String) {
        self.reason = reason
    }
}

/// A refusal of ``CurriculumBandFiller/fill(band:perBand:authored:attempts:seed:seen:candidate:)``.
public enum CurriculumFillError: Error, Sendable, Equatable {
    /// An input outside its range, named by its parameter: "band" (below 0), "perBand" (below 1), "authored"
    /// (outside 0 … perBand, `fill`) or "position" (outside 0 ..< perBand, `fillOne`). Raised before any seed is
    /// derived or any candidate requested.
    case shape(String)
    /// The generated level at global index `level` of band `band` had no accepted attempt; `rejections` are that
    /// level's counts by reason (empty when the attempt count is 0 or below).
    case exhausted(band: Int, level: Int, rejections: [String: Int])

    /// The stable reason code: `vc.curriculum.shape` or `vc.curriculum.exhausted`.
    public var reasonCode: String {
        switch self {
        case .shape: "vc.curriculum.shape"
        case .exhausted: "vc.curriculum.exhausted"
        }
    }
}

/// The generated part of one band: its accepted candidates, its rejection tally and the grown seen set.
public struct CurriculumBandFill<Value: Sendable>: Sendable {
    /// The accepted candidates, one per generated position (perBand − authored of them), sorted ascending by
    /// (order, fingerprint).
    public let generated: [CurriculumCandidate<Value>]
    /// The rejection counts by reason, summed over the band's generated levels.
    public let rejections: [String: Int]
    /// The input seen set plus every accepted key and fingerprint.
    public let seen: Set<String>
}

/// One generated position of a band: its first accepted candidate, that attempt's index and the counts before it.
public struct CurriculumSlotFill<Value: Sendable>: Sendable {
    /// The first accepted candidate of the position, as the caller's closure returned it.
    public let candidate: CurriculumCandidate<Value>
    /// The 0-based index of the accepted attempt, in 0 ..< attempts; equals the sum of ``rejections``.
    public let attempt: Int
    /// The rejection counts by reason of the attempts before the accepted one (empty when attempt 0 was accepted).
    public let rejections: [String: Int]
}

/// The shared band-filling loop of a seeded procedural curriculum (game-free; research D1).
public enum CurriculumBandFiller {
    /// Fills the generated positions `authored ..< perBand` of band `band` (global index band · perBand + position):
    /// level seed `SeedDerivation.derive(seed, index:)`, attempt k with `SeededRandom(seed: derive(levelSeed,
    /// index: k))` for k in 0 ..< max(0, attempts); the first accepted candidate ends the attempts.
    ///
    /// Each level's rejection reasons are counted and added to the band's tally; an accepted candidate's key, then its
    /// fingerprint, join the seen set before the next position's closure calls, which receive the set as it stands.
    /// The candidates are returned sorted ascending by (order, fingerprint). Each position is filled by
    /// ``fillOne(band:perBand:position:attempts:seed:seen:candidate:)`` (R03-G14-03).
    ///
    /// Deterministic: the result depends only on the arguments and the closure's answers; the closure is called for
    /// positions in ascending order, attempts in ascending order. Cost: at most
    /// (perBand − authored) · max(0, attempts) closure calls, plus O(n log n) to sort the n accepted candidates.
    /// - Parameters:
    ///   - band: The band index, ≥ 0.
    ///   - perBand: The levels per band, ≥ 1.
    ///   - authored: The authored levels at the start of the band, 0 … perBand; they are not generated here.
    ///   - attempts: The attempts per generated level; 0 or below exhausts the first generated level at once.
    ///   - seed: The curriculum (manifest) seed.
    ///   - seen: The keys and fingerprints already used (the band's authored levels, for example).
    ///   - candidate: Draws one candidate from `random` given the current seen set; a rejection names its reason.
    /// - Throws: ``CurriculumFillError/shape(_:)`` for an input outside its range (checked before any work);
    ///   ``CurriculumFillError/exhausted(band:level:rejections:)`` for the first generated level without an accepted
    ///   attempt, with its global index and its own counts.
    public static func fill<Value: Sendable>(
        band: Int, perBand: Int, authored: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(CurriculumFillError) -> CurriculumBandFill<Value> {
        guard band >= 0 else { throw .shape("band") }
        guard perBand >= 1 else { throw .shape("perBand") }
        guard authored >= 0 && authored <= perBand else { throw .shape("authored") }
        var seenSoFar: Set<String> = seen
        var totals: [String: Int] = [:]
        var generated: [CurriculumCandidate<Value>] = []
        for position in authored..<perBand {
            // The guards above keep band, perBand and position in range, so fillOne can only throw `exhausted`,
            // with this level's global index and own counts; the totals are discarded with the throw, as before.
            let slot: CurriculumSlotFill<Value> = try fillOne(band: band, perBand: perBand, position: position,
                                                              attempts: attempts, seed: seed, seen: seenSoFar,
                                                              candidate: candidate)
            for (reason, count) in slot.rejections { totals[reason, default: 0] += count }
            seenSoFar.insert(slot.candidate.key)
            seenSoFar.insert(slot.candidate.fingerprint)
            generated.append(slot.candidate)
        }
        generated.sort { (a: CurriculumCandidate<Value>, b: CurriculumCandidate<Value>) -> Bool in
            a.order != b.order ? a.order < b.order : a.fingerprint < b.fingerprint
        }
        return CurriculumBandFill(generated: generated, rejections: totals, seen: seenSoFar)
    }

    /// Fills the single generated position `position` of band `band` exactly as
    /// ``fill(band:perBand:authored:attempts:seed:seen:candidate:)`` fills it: global index band · perBand + position,
    /// level seed `SeedDerivation.derive(seed, index:)`, attempt k with `SeededRandom(seed: derive(levelSeed,
    /// index: k))` for k in 0 ..< max(0, attempts); the first accepted candidate ends the attempts.
    ///
    /// Every attempt's closure call receives `seen` unchanged; nothing is inserted here (the caller adds the accepted
    /// key and fingerprint). Deterministic: the result depends only on the arguments and the closure's answers;
    /// attempts run in ascending order. Cost: at most max(0, attempts) closure calls plus O(r) for r distinct reasons.
    /// - Parameters:
    ///   - band: The band index, ≥ 0.
    ///   - perBand: The levels per band, ≥ 1.
    ///   - position: The position within the band, 0 ..< perBand.
    ///   - attempts: The attempts for this level; 0 or below exhausts it at once with empty counts.
    ///   - seed: The curriculum (manifest) seed.
    ///   - seen: The keys and fingerprints already used, passed to every closure call.
    ///   - candidate: Draws one candidate from `random` given `seen`; a rejection names its reason.
    /// - Returns: The accepted candidate, its attempt index and the counts by reason of the attempts before it.
    /// - Throws: ``CurriculumFillError/shape(_:)`` "band", "perBand" or "position", checked in that order before any
    ///   work; ``CurriculumFillError/exhausted(band:level:rejections:)`` with the global index and this level's counts
    ///   when no attempt is accepted.
    public static func fillOne<Value: Sendable>(
        band: Int, perBand: Int, position: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(CurriculumFillError) -> CurriculumSlotFill<Value> {
        guard band >= 0 else { throw .shape("band") }
        guard perBand >= 1 else { throw .shape("perBand") }
        guard position >= 0 && position < perBand else { throw .shape("position") }
        let index: Int = band * perBand + position
        var counts: [String: Int] = [:]
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            switch candidate(&random, seen) {
            case .success(let accepted):
                return CurriculumSlotFill(candidate: accepted, attempt: attempt, rejections: counts)
            case .failure(let rejection):
                counts[rejection.reason, default: 0] += 1
            }
        }
        throw .exhausted(band: band, level: index, rejections: counts)
    }
}

/// An error type that can carry the failures of the mapped ``CurriculumBandFiller`` fill as well as the manifest
/// problems: the curriculum games' error enums conform with their existing
/// `exhausted(band:level:rejections:)` case (R03-G06-03 T-R03G0603-026).
public protocol CurriculumFillFailure: CurriculumManifestFailure {
    /// The first generated level without an accepted attempt, with its band, global index and own counts.
    static func exhausted(band: Int, level: Int, rejections: [String: Int]) -> Self
}

extension CurriculumBandFiller {
    /// ``fill(band:perBand:authored:attempts:seed:seen:candidate:)`` with its failure carried as `Failure`:
    /// ``CurriculumFillError/exhausted(band:level:rejections:)`` as `Failure.exhausted` with the same values and
    /// ``CurriculumFillError/shape(_:)`` with reason r as `Failure.shape(band: band, reason: r)`, the mapping the
    /// curriculum compilers each wrote. Same determinism and cost as the unmapped fill.
    /// - Throws: the mapped failure as `Failure`.
    public static func fill<Value: Sendable, Failure: CurriculumFillFailure>(
        band: Int, perBand: Int, authored: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        as failure: Failure.Type,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(Failure) -> CurriculumBandFill<Value> {
        do throws(CurriculumFillError) {
            return try fill(band: band, perBand: perBand, authored: authored, attempts: attempts, seed: seed,
                            seen: seen, candidate: candidate)
        } catch {
            switch error {
            case .exhausted(let failedBand, let level, let rejections):
                throw Failure.exhausted(band: failedBand, level: level, rejections: rejections)
            case .shape(let reason):
                throw Failure.shape(band: band, reason: reason)
            }
        }
    }
}

extension CurriculumBandFiller {
    /// ``fillOne(band:perBand:position:attempts:seed:seen:candidate:)`` with its failure carried as `Failure`, mapped
    /// as the mapped ``fill(band:perBand:authored:attempts:seed:seen:as:candidate:)`` maps it:
    /// ``CurriculumFillError/exhausted(band:level:rejections:)`` as `Failure.exhausted` with the same values and
    /// ``CurriculumFillError/shape(_:)`` with reason r as `Failure.shape(band: band, reason: r)`. Same determinism and
    /// cost as the unmapped fillOne.
    /// - Throws: the mapped failure as `Failure`.
    public static func fillOne<Value: Sendable, Failure: CurriculumFillFailure>(
        band: Int, perBand: Int, position: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        as failure: Failure.Type,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(Failure) -> CurriculumSlotFill<Value> {
        do throws(CurriculumFillError) {
            return try fillOne(band: band, perBand: perBand, position: position, attempts: attempts, seed: seed,
                               seen: seen, candidate: candidate)
        } catch {
            switch error {
            case .exhausted(let failedBand, let level, let rejections):
                throw Failure.exhausted(band: failedBand, level: level, rejections: rejections)
            case .shape(let reason):
                throw Failure.shape(band: band, reason: reason)
            }
        }
    }
}
