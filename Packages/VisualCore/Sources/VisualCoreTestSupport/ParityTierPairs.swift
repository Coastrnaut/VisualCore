// ParityTierPairs — feature R03-G08-09 T-R03G0809-005 (agent H) (research D11, lift Q1; CLAUDE.md rule 13): the
// class × tier parity bookkeeping three round-three look parity tests carried as their own copies
// (Packages/ExperiencesRound03/*/ExperienceTests/*LookParityTests.swift):
//   - Color Alchemy Spires: `tierCases` (217-229), its `everyPair` loop (533-536), the pair insert of
//     `compareTierGrids` (425);
//   - Gradient Locksmith: `tierCases` (192-203), `everyPair` (495-498), the pair insert of `compareTierGrids` (362);
//   - Bessel Fountain: `classTierCases` (205-217), `listedPairs` (219-227), the `everyPair` loop (510-513), the pair
//     insert of `compareGrids` (~405) and the `wanted` sets (448, 460-461, 616).
// A (class, tier) pair is the integer slot · tierCount + tier, as every copy encoded it; the sets and case arrays
// returned equal the copies' element for element and in the same order, so every drawn grid, `PROBE look-parity`
// line and `#expect` text stays unchanged. Each game keeps its representative table, its own case builder and its
// texts. Test-only (rule R5). No clock, no random source.
import Foundation

extension ParityGrid {
    /// The integer of the (class, tier) pair: `slot` · `tierCount` + `tier`, the encoding of the games' parity pair
    /// sets (`partClass.rawValue * tierCount + tier`).
    ///
    /// Unique for `tier` in 0 ..< `tierCount` and slots ≥ 0. Cost: O(1). Deterministic.
    public static func pair(slot: Int, tier: Int, tierCount: Int) -> Int {
        slot * tierCount + tier
    }

    /// Every (class, tier) pair of `slots` at tiers 0 ..< `tierCount`: `pair(slot:tier:tierCount:)` of each slot and
    /// tier, the `everyPair` set the games' every-tier tests compare the drawn pairs with.
    ///
    /// Empty for no slots or a `tierCount` below 1. Cost: O(slots · tierCount). Deterministic.
    public static func everyPair(slots: [Int], tierCount: Int) -> Set<Int> {
        var pairs: Set<Int> = []
        guard tierCount > 0 else { return pairs }
        for slot in slots {
            for tier in 0..<tierCount { pairs.insert(pair(slot: slot, tier: tier, tierCount: tierCount)) }
        }
        return pairs
    }

    /// The (class, tier) pairs of `cases`: `pair(slot:tier:tierCount:)` of each case's `slot` and `tier`; a case
    /// whose `slot` is nil (a backdrop or gate grid without a part class) is skipped, as in Bessel Fountain's
    /// `listedPairs`.
    ///
    /// - Parameters:
    ///   - cases: The parity cases, of the game's own type.
    ///   - tierCount: The look tiers of the game's table.
    ///   - slot: The class slot of a case (its part class's raw value), nil for none; called once per case.
    ///   - tier: The look tier of a case; called once per case with a slot.
    /// - Returns: The set of pairs. Cost: O(n) closure calls. Deterministic when the closures are.
    public static func pairs<Case>(_ cases: [Case], tierCount: Int, slot: (Case) -> Int?,
                                   tier: (Case) -> Int) -> Set<Int> {
        var result: Set<Int> = []
        for item in cases {
            guard let caseSlot = slot(item) else { continue }
            result.insert(pair(slot: caseSlot, tier: tier(item), tierCount: tierCount))
        }
        return result
    }

    /// The class × tier parity cases: for each representative in order, the first case of `cases` whose `name` is
    /// its `base` (a representative without one is skipped), then `make(base, className, tier)` for each tier of
    /// `tiers` in ascending order, as the games' `tierCases` / `classTierCases` built them.
    ///
    /// - Parameters:
    ///   - representatives: Each class's name in the new case names and the name of its base case.
    ///   - cases: The game's parity cases, searched in list order.
    ///   - tiers: The look tiers built per representative (0 ..< 4 in Spires and Locksmith, 1 ..< 4 in Fountain).
    ///   - name: The name of a case.
    ///   - make: The game's case builder: the base case, the class name and the tier, in that order (it may return
    ///     the base itself, as Spires and Locksmith do at tier 0).
    /// - Returns: representatives found × `tiers.count` cases, representative-major. Cost: O(representatives ·
    ///   (cases + tiers)) closure calls. Deterministic when the closures are.
    public static func tierCases<Case>(representatives: [(className: String, base: String)], in cases: [Case],
                                       tiers: Range<Int>, name: (Case) -> String,
                                       make: (Case, String, Int) -> Case) -> [Case] {
        var out: [Case] = []
        for representative in representatives {
            var found: Case?
            for item in cases where name(item) == representative.base {
                found = item
                break
            }
            guard let base = found else { continue }
            for tier in tiers { out.append(make(base, representative.className, tier)) }
        }
        return out
    }
}
