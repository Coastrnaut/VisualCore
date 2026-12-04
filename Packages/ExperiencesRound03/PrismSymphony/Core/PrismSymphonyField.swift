// PrismSymphonyField — feature R03-G03-01 T-R03G0301-009 (FR-R03G0301-005 … 007, 011; SC-R03G0301-004, 007;
// clarifications 1 … 3, 6 and the second pass (clarification 3: conflict order); research D4, D9; contract
// specs/r03-g03-01-domain-rules-normalized-action-cont/contracts/prism-symphony-core.md). The exact chromatic field of
// a level at a prism setting: the transfers, every voice hue, the chord test of every junction, the neighbour
// conflicts and the judgement. CPU integer truth in Z_12 with the shared `HueStep` and `ChordKind`; the renderer only
// portrays it.
//
// Transfers: δ_p = allowed[i mod n] of prism p (n its list length, the remainder taken non-negative), i the setting's
// index for p, or the prism's start when the setting lists fewer indices than prisms. Hues: h(v, 0) = source of v and
// h(v, k) = h(v, k − 1) + δ of the k-th prism of v's path, reduced once per step (`HueStep.adding`), so h(v, k) =
// (s_v + δ_1 + … + δ_k) mod 12 exactly. Junction j is sounded when `ChordKind.roots(sounding:)` of its three hues
// (h(A, k_A), h(B, k_B), h(C, k_C), voice order irrelevant) is non-empty, restricted to the fixed root when one is
// given; two equal hues never sound a chord. Conflicts: the listed pairs in stored order, then the implied pairs
// (prism order; (A, B), (A, C), (B, C)), each kept when its two hues are equal. The reason of a non-solving judgement
// is the first unsounded junction, else the first conflict.
//
// The judgement digest enumerates every setting in odometer order (the last prism fastest, indices from 0) and
// hashes (`StableHash.sha256Hex`) the UTF-8 text of one LF-terminated line per setting:
// `<indices>|<hues A>;<hues B>;<hues C>|<roots of junction 0>;…|<conflict 0>;…|<1 solved, else 0>`, each list
// comma-separated decimal integers, a conflict written `<voice>.<k>-<voice>.<k>` (a, then b). Defined only for levels
// of at most 4,096 settings. Cost of a judgement: at most 3 · 13 hues, 6 chord tests of 12 roots and 32 + 72 pair
// tests; no caches.

import Foundation
import VisualCoreMath

/// The full judgement of one prism setting: every hue, every junction's sounding roots and every conflict.
///
/// Ranges: `hues[v]` has the voice's path length + 1 entries (positions 0 … path length); `junctionRoots[j]` holds
/// the sorted roots 0 … 11 at which junction j sounds its kind (only its fixed root when it has one; empty when
/// unsounded; up to three for augmented); `conflicts` lists equal-hue pairs, listed then implied order. Cost: O(1)
/// per property except as stated. Deterministic.
public struct PrismJudgement: Sendable, Equatable {
    /// The hue of every voice at every position, per voice A, B, C, positions 0 … path length.
    public let hues: [[HueStep]]
    /// Per junction in order, the sorted roots that sound its kind (filtered to its fixed root when it has one).
    public let junctionRoots: [[HueStep]]
    /// The neighbour pairs carrying equal hues: listed pairs in stored order, then implied pairs in prism order.
    public let conflicts: [NeighbourPair]

    /// The judgement of `hues`, `junctionRoots` and `conflicts`, unchecked. Cost: O(1).
    public init(hues: [[HueStep]], junctionRoots: [[HueStep]], conflicts: [NeighbourPair]) {
        self.hues = hues
        self.junctionRoots = junctionRoots
        self.conflicts = conflicts
    }

    /// The first junction in order that does not sound its chord, or nil when all do. Cost: O(junctions).
    public var firstUnsounded: Int? {
        for index in 0..<junctionRoots.count where junctionRoots[index].isEmpty { return index }
        return nil
    }

    /// True when every junction is sounded and no neighbour pair carries one hue twice. Cost: O(junctions).
    public var isSolved: Bool { firstUnsounded == nil && conflicts.isEmpty }
}

/// The exact hue field of a Prism Symphony level: pure functions of the level and a prism setting.
public enum PrismSymphonyField {
    /// The largest number of settings ``judgementDigest(_:)`` enumerates: 4,096.
    public static let digestLimit: Int = 4_096

    /// The transfer of every prism at `settings`: `allowed[index mod n]` (non-negative remainder), the prism's start
    /// for a missing index. Values 1 … 11, one per prism in level order.
    ///
    /// Cost: O(prisms). Deterministic; never traps.
    public static func transfers(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [Int] {
        var result: [Int] = []
        result.reserveCapacity(level.prisms.count)
        for prism in 0..<level.prisms.count {
            let allowed: [Int] = level.prisms[prism].allowed
            let raw: Int = prism < settings.indices.count ? settings.indices[prism] : level.prisms[prism].start
            let count: Int = allowed.count
            let index: Int = ((raw % count) + count) % count
            result.append(allowed[index])
        }
        return result
    }

    /// The hue of every voice at every position at `settings`: per voice, path length + 1 steps with h(v, 0) the
    /// source and h(v, k) = h(v, k − 1) + δ of the k-th prism of the path (mod 12).
    ///
    /// Cost: O(prisms + 3 · 13). Deterministic and exact (integers only).
    public static func hues(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [[HueStep]] {
        let delta: [Int] = transfers(level, settings)
        var result: [[HueStep]] = []
        for voice in level.voices {
            var hue: HueStep = HueStep(wrapping: voice.source)
            var row: [HueStep] = [hue]
            for prism in voice.path {
                hue = hue.adding(delta[prism])
                row.append(hue)
            }
            result.append(row)
        }
        return result
    }

    /// The judgement of `settings`: every hue, the roots at which each junction sounds its kind (restricted to a fixed
    /// root) and the equal-hue neighbour pairs (listed in stored order, then implied in prism order).
    ///
    /// Cost: O(prisms · path + junctions · 12 + listed + implied); at the limits under 200 integer tests.
    /// Deterministic; depends only on the level and the settings.
    public static func judge(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> PrismJudgement {
        let table: [[HueStep]] = hues(level, settings)
        var roots: [[HueStep]] = []
        for junction in level.junctions {
            var sounding: [HueStep] = []
            for voice in 0..<PrismSymphonyLevel.voiceCount {
                sounding.append(table[voice][junction.at[voice]])
            }
            var found: [HueStep] = junction.kind.roots(sounding: sounding)
            if let fixed = junction.root {
                var kept: [HueStep] = []
                for root in found where root.rawValue == fixed { kept.append(root) }
                found = kept
            }
            roots.append(found)
        }
        var conflicts: [NeighbourPair] = []
        for pair in level.neighbours + level.impliedPairs {
            if table[pair.a.voice][pair.a.k] == table[pair.b.voice][pair.b.k] { conflicts.append(pair) }
        }
        return PrismJudgement(hues: table, junctionRoots: roots, conflicts: conflicts)
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the canonical text of the judgement of
    /// every setting of `level`, in odometer order with the last prism fastest; nil when the level has more than
    /// ``digestLimit`` (4,096) settings (the product of the allowed-list lengths).
    ///
    /// Cost: O(settings · judgement), at most 4,096 judgements. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: PrismSymphonyLevel) -> String? {
        var total: Int = 1
        for prism in level.prisms {
            total *= prism.allowed.count
            if total > digestLimit { return nil }
        }
        var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
        var text: String = ""
        for _ in 0..<total {
            let judgement: PrismJudgement = judge(level, PrismSettings(indices: indices))
            text += digestLine(indices: indices, judgement: judgement)
            var prism: Int = level.prisms.count - 1
            while prism >= 0 {
                indices[prism] += 1
                if indices[prism] < level.prisms[prism].allowed.count { break }
                indices[prism] = 0
                prism -= 1
            }
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// One LF-terminated digest line: indices, hues, junction roots, conflicts and the solved flag (see the header).
    static func digestLine(indices: [Int], judgement: PrismJudgement) -> String {
        var hueRows: [String] = []
        for row in judgement.hues { hueRows.append(joined(row.map(\.rawValue))) }
        var rootRows: [String] = []
        for row in judgement.junctionRoots { rootRows.append(joined(row.map(\.rawValue))) }
        var pairs: [String] = []
        for pair in judgement.conflicts {
            pairs.append("\(pair.a.voice).\(pair.a.k)-\(pair.b.voice).\(pair.b.k)")
        }
        let solved: String = judgement.isSolved ? "1" : "0"
        return joined(indices) + "|" + hueRows.joined(separator: ";") + "|" + rootRows.joined(separator: ";") + "|"
            + pairs.joined(separator: ";") + "|" + solved + "\n"
    }

    /// The comma-separated decimal text of `values`.
    private static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }
}
