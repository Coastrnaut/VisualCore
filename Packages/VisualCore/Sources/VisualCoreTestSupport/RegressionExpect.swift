// RegressionExpect.swift — feature R03-G04-09 T-R03G0409-004 (agent B) (research D9 L3, L5): the regression-test
// helpers of the round-three games (expected failures, failure texts, the well-formed shape, the last-hex-digit
// digest flip and the shipped band loop with its `PROBE regression band=` line), lifted from Prism Symphony's, Ripple
// Clockwork's and Harmonic Helix's regression tests, and the tier-independence checks of their golden tests
// (clamped tier setter, reset keeps the tier, digest and save bytes equal at every tier). Test-only (rule R5).
// Texts and the probe line are byte-equal to the games'; helpers return problems instead of calling `#expect`, so the
// module needs no test framework. No clock, no random source, no file access.
import Foundation
import VisualCoreExperience

/// One shipped band checked by `RegressionExpect.band`: the levels in it, their failures in check order and the
/// probe line it printed.
public struct RegressionBand: Sendable, Equatable {
    /// The number of entries whose index falls in the band.
    public let levels: Int
    /// The failures of those entries, concatenated in entry order.
    public let failures: [RegressionFailure]
    /// "PROBE regression band=<band> levels=<levels> failures=<count>".
    public let probe: String

    /// A checked band. Cost: O(1).
    public init(levels: Int, failures: [RegressionFailure], probe: String) {
        self.levels = levels
        self.failures = failures
        self.probe = probe
    }
}

/// Pure helpers for the games' regression tests. Every function is deterministic and allocation-light.
public enum RegressionExpect {
    /// The failures of `parts` for `level`, sorted by part (the order the checkers return them in).
    /// Cost: O(p log p) in the number of parts.
    public static func expected(level: String, parts: [String]) -> [RegressionFailure] {
        var result: [RegressionFailure] = []
        for part in parts.sorted() { result.append(RegressionFailure(level: level, part: part)) }
        return result
    }

    /// The texts "level <level> <part>" of `parts`, sorted by part (Ripple Clockwork's `expected`).
    /// Cost: O(p log p).
    public static func expectedTexts(level: String, parts: [String]) -> [String] {
        texts(expected(level: level, parts: parts))
    }

    /// The texts of `failures`, in order. Cost: O(n).
    public static func texts(_ failures: [RegressionFailure]) -> [String] {
        var result: [String] = []
        for failure in failures { result.append(failure.text) }
        return result
    }

    /// The problems with the shape every failure list must have: sorted by level then part, each text
    /// "level <level> <part>", every part one of `parts`. Empty when well formed. Cost: O(n log n).
    public static func wellFormed(_ failures: [RegressionFailure], parts: [String]) -> [String] {
        let known: Set<String> = Set(parts)
        var problems: [String] = []
        if failures != failures.sorted() { problems.append("failures are sorted by level, then part") }
        for failure in failures {
            let text: String = "level \(failure.level) \(failure.part)"
            if failure.text != text { problems.append("text \(failure.text) is not \(text)") }
            if !known.contains(failure.part) { problems.append("unknown part \(failure.part)") }
        }
        return problems
    }

    /// `digest` with its last character replaced: "1" when it was "0", otherwise "0" (the games' curriculum-digest
    /// alteration). An empty text gives "0". Cost: O(n).
    public static func flippedDigest(_ digest: String) -> String {
        guard let last: Character = digest.last else { return "0" }
        return String(digest.dropLast()) + (last == "0" ? "1" : "0")
    }

    /// "PROBE regression band=<band> levels=<levels> failures=<failures>", as the games print it. Cost: O(1).
    public static func probeLine(band: Int, levels: Int, failures: Int) -> String {
        "PROBE regression band=\(band) levels=\(levels) failures=\(failures)"
    }

    /// Checks every entry whose `index` divided by `size` equals `band` with `check`, in entry order, and prints
    /// the probe line when `printsProbe` (Prism Symphony's band test prints none). Cost: one `check` per entry in
    /// the band and O(n) for the rest.
    public static func band<Entry>(entries: [Entry], band: Int, size: Int = 20, index: (Entry) -> Int,
                                   printsProbe: Bool = true,
                                   check: (Entry) throws -> [RegressionFailure]) rethrows -> RegressionBand {
        var failures: [RegressionFailure] = []
        var levels: Int = 0
        for entry in entries where index(entry) / size == band {
            failures += try check(entry)
            levels += 1
        }
        let probe: String = probeLine(band: band, levels: levels, failures: failures.count)
        if printsProbe { print(probe) }
        return RegressionBand(levels: levels, failures: failures, probe: probe)
    }
}

/// The tier-independence checks of the games' golden tests: the quality tier is clamped, a reset keeps it, and the
/// state digest and the save bytes are equal at every tier. The game supplies how its tier, digest and save are
/// read. Deterministic; returns problems instead of failing.
public enum TierChecks {
    /// The clamp problems of `start` (a fresh core): tier 0 first; -1 → 0; 9 → `Core.qualityTiers` - 1;
    /// `kept` (default 2, clamped into the tiers) stays; and a reset keeps it ("reset keeps the tier").
    /// Cost: five tier reads and one reset.
    public static func clampProblems<Core: ExperienceCore>(_ start: Core, kept: Int = 2,
                                                           tier: (Core) -> Int) -> [String] {
        let top: Int = max(0, Core.qualityTiers - 1)
        let middle: Int = min(max(0, kept), top)
        var core: Core = start
        var problems: [String] = []
        if tier(core) != 0 { problems.append("fresh tier \(tier(core)), not 0") }
        core.setQualityTier(-1)
        if tier(core) != 0 { problems.append("tier -1 set \(tier(core)), not 0") }
        core.setQualityTier(9)
        if tier(core) != top { problems.append("tier 9 set \(tier(core)), not \(top)") }
        core.setQualityTier(middle)
        if tier(core) != middle { problems.append("tier \(middle) set \(tier(core))") }
        core.reset()
        if tier(core) != middle { problems.append("reset keeps the tier") }
        return problems
    }

    /// The equality problems of each named core at every tier 0 ..< `Core.qualityTiers`: "<name> tier <t>: tier"
    /// when the tier is not stored, "<name> tier <t>: digest" and "<name> tier <t>: save" (the games' messages) when
    /// the digest or the save bytes differ from the core's own at its current tier. Cost: one digest and one save
    /// per core and tier.
    public static func equalityProblems<Core: ExperienceCore>(cores: [(name: String, core: Core)],
                                                              tier: (Core) -> Int,
                                                              digest: (Core) throws -> String,
                                                              save: (Core) throws -> Data) rethrows -> [String] {
        var problems: [String] = []
        for (name, base) in cores {
            let baseDigest: String = try digest(base)
            let bytes: Data = try save(base)
            for level in 0..<Core.qualityTiers {
                var core: Core = base
                core.setQualityTier(level)
                if tier(core) != level { problems.append("\(name) tier \(level): tier") }
                if try digest(core) != baseDigest { problems.append("\(name) tier \(level): digest") }
                if try save(core) != bytes { problems.append("\(name) tier \(level): save") }
            }
        }
        return problems
    }

    /// `clampProblems(start, tier:)` followed by `equalityProblems(cores:tier:digest:save:)`. Empty when the tier
    /// is presentation only. Cost: the sum of both.
    public static func problems<Core: ExperienceCore>(start: Core, cores: [(name: String, core: Core)],
                                                      tier: (Core) -> Int,
                                                      digest: (Core) throws -> String,
                                                      save: (Core) throws -> Data) rethrows -> [String] {
        let clamped: [String] = clampProblems(start, tier: tier)
        let equal: [String] = try equalityProblems(cores: cores, tier: tier, digest: digest, save: save)
        return clamped + equal
    }
}
