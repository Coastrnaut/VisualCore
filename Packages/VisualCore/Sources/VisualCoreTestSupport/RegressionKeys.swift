// RegressionKeys.swift — feature R03-G05-09 T-R03G0509-003 (agent G) (research D9, lifts M4, M5): the regression-test
// fixtures Harmonic Archipelago, Ripple Clockwork and Harmonic Helix each held in their CoreTests regression tests
// (the two-level in-memory copy `pair`, the parts named for one level, the curriculum-digest alteration test; A 46-117
// and 327-339, H 46-114 and 229-244, R 55-120 and 259-268), and the isolated-run switch of the games' memory tests,
// which each game spelled from its name ("HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED", …). Additive: no existing signature
// or behaviour changes. Test-only (rule R5). No Testing import: checks return problem texts and the caller records
// them. No clock, no random source, no file access.
import VisualCoreExperience

/// The shape every round-three curriculum shares (Archipelago, Prism, Ripple, Helix, Spires): id, seed, entries in
/// catalog order, rejection totals, the catalog digest and the unchecked memberwise initializer. A game's test target
/// declares the conformance (`extension ClockCurriculum: @retroactive RegressionCurriculum {}`): every requirement
/// is already public on the game's curriculum, so the body is empty.
public protocol RegressionCurriculum {
    /// The catalog entry type.
    associatedtype Entry
    /// The catalog id (the manifest's id).
    var id: String { get }
    /// The manifest's seed.
    var seed: UInt64 { get }
    /// The entries in catalog order.
    var entries: [Entry] { get }
    /// The rejected generated candidates by reason.
    var rejections: [String: Int] { get }
    /// The lowercase hex catalog digest of the entries.
    var digest: String { get }
    /// The catalog of the given values, unchecked.
    init(id: String, seed: UInt64, entries: [Entry], rejections: [String: Int])
}

extension RegressionExpect {
    // MARK: - M4: the regression-test fixtures

    /// An in-memory copy of `shipped` holding `altered` then `untouched` (id, seed and rejections kept), the games'
    /// `pair(_:_:)`; the caller passes its loaded catalog (`try catalog()`). Cost: O(1) plus the entry copies.
    /// Deterministic.
    public static func pair<Catalog: RegressionCurriculum>(_ altered: Catalog.Entry, _ untouched: Catalog.Entry,
                                                           shipped: Catalog) -> Catalog {
        Catalog(id: shipped.id, seed: shipped.seed, entries: [altered, untouched], rejections: shipped.rejections)
    }

    /// The parts named for level `id` in `failures`, in order (the games' `parts(_:level:)`). Cost: O(n).
    /// Deterministic.
    public static func parts(_ failures: [RegressionFailure], level id: String) -> [String] {
        var result: [String] = []
        for failure in failures where failure.level == id { result.append(failure.part) }
        return result
    }

    /// The failure a curriculum-digest alteration must give, and nothing else: "level catalog digest"
    /// (`RegressionCheck.catalogItem`, `RegressionCheck.digestPart`). Cost: O(1).
    public static var digestFailure: RegressionFailure {
        RegressionFailure(level: RegressionCheck.catalogItem, part: RegressionCheck.digestPart)
    }

    /// The games' `curriculumDigestAlterationIsNamed` body on `digest` (the in-memory copy's own digest): the
    /// pinned digest `flippedDigest(digest)` must differ from it ("the flipped digest equals the digest"), and
    /// `check(wrong)` (the game's `check(catalog: copy, digest: wrong)`) must be well formed against `parts` (each
    /// `wellFormed(_:parts:)` problem, as Ripple and Helix record them) and exactly `[digestFailure]` ("failures:
    /// <texts>", the games' comment). Empty when the alteration is named. The caller records every text.
    /// Cost: one `check` call plus O(n log n) in its failures. Deterministic when `check` is.
    public static func digestAlterationProblems(digest: String, parts: [String],
                                                check: (String) -> [RegressionFailure]) -> [String] {
        var problems: [String] = []
        let wrong: String = flippedDigest(digest)
        if wrong == digest { problems.append("the flipped digest equals the digest") }
        let failures: [RegressionFailure] = check(wrong)
        problems.append(contentsOf: wellFormed(failures, parts: parts))
        if failures != [digestFailure] { problems.append("failures: \(texts(failures))") }
        return problems
    }

    /// `digestAlterationProblems(digest:parts:check:)` on `copy.digest`, with `check` given the copy and the wrong
    /// digest: a game passes `{ RippleRegression.check(catalog: $0, digest: $1) }`. Cost: as that body.
    /// Deterministic when `check` is.
    public static func digestAlterationProblems<Catalog: RegressionCurriculum>(
        _ copy: Catalog, parts: [String], check: (Catalog, String) -> [RegressionFailure]
    ) -> [String] {
        digestAlterationProblems(digest: copy.digest, parts: parts, check: { (wrong: String) -> [RegressionFailure] in
            check(copy, wrong)
        })
    }
}

// MARK: - M5: the isolated memory run

extension FootprintCycles {
    /// The suffix of every isolated-run switch: "_MEMORY_ISOLATED".
    public static let isolatedSuffix: String = "_MEMORY_ISOLATED"

    /// The environment switch that applies a game's footprint bound, spelled from its memory name `game` (the
    /// kebab-case name of its memory lines): ASCII letters upper-cased, ASCII digits kept, every other character
    /// "_", then `isolatedSuffix`. "harmonic-archipelago" gives "HARMONIC_ARCHIPELAGO_MEMORY_ISOLATED",
    /// "prism-symphony" "PRISM_SYMPHONY_MEMORY_ISOLATED", "ripple-clockwork" "RIPPLE_CLOCKWORK_MEMORY_ISOLATED",
    /// "harmonic-helix" "HARMONIC_HELIX_MEMORY_ISOLATED" and "color-alchemy-spires"
    /// "COLOR_ALCHEMY_SPIRES_MEMORY_ISOLATED" (the four games' literals). Locale independent. Cost: O(n).
    /// Deterministic.
    public static func isolatedKey(game: String) -> String {
        var key: String = ""
        for scalar in game.unicodeScalars {
            let value: UInt32 = scalar.value
            if value >= 0x61 && value <= 0x7A {
                key.unicodeScalars.append(Unicode.Scalar(value - 0x20) ?? "_")
            } else if (value >= 0x41 && value <= 0x5A) || (value >= 0x30 && value <= 0x39) {
                key.unicodeScalars.append(scalar)
            } else {
                key.unicodeScalars.append("_")
            }
        }
        return key + isolatedSuffix
    }
}
