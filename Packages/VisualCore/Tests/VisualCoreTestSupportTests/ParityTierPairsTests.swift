// ParityTierPairsTests — feature R03-G08-09 T-R03G0809-004 (agent H) (research D11, lift Q1): the class × tier
// parity bookkeeping (`ParityGrid.pair`, `everyPair`, `pairs`, `tierCases`) on literal inputs, against the copies
// Color Alchemy Spires, Gradient Locksmith and Bessel Fountain carried in their LookParityTests (the encoding
// slot · tierCount + tier, a nil slot skipped, the first case named by a representative, the tiers in order).
// Loops instead of nested closure literals (CI type-check). No clock, no random source.
import Foundation
import Testing
import VisualCoreTestSupport

/// A parity case of a game's own shape: a name, an optional class slot, a tier and a field only some cases carry.
private struct TierCase: Equatable {
    let name: String
    let slot: Int?
    let tier: Int
    let marker: String
}

/// The case names of `cases`, in order.
private func names(_ cases: [TierCase]) -> [String] {
    var result: [String] = []
    for item in cases { result.append(item.name) }
    return result
}

@Suite struct ParityTierPairsTests {
    @Test func pairIsSlotTimesTierCountPlusTier() {
        #expect(ParityGrid.pair(slot: 2, tier: 3, tierCount: 4) == 11)
        #expect(ParityGrid.pair(slot: 0, tier: 0, tierCount: 4) == 0)
        // Not tier · slots + slot (3 · 3 + 2 = 11 too, so a second pair separates the two encodings).
        #expect(ParityGrid.pair(slot: 1, tier: 2, tierCount: 4) == 6)
        #expect(ParityGrid.pair(slot: 3, tier: 0, tierCount: 2) == 6)
    }

    @Test func everyPairCoversEachSlotAtEachTier() {
        #expect(ParityGrid.everyPair(slots: [0, 1], tierCount: 2) == [0, 1, 2, 3])
        #expect(ParityGrid.everyPair(slots: [], tierCount: 4).isEmpty)
        #expect(ParityGrid.everyPair(slots: [2], tierCount: 3) == [6, 7, 8])
        var copied: Set<Int> = []
        let slots: [Int] = [0, 3, 5]
        for slot in slots {
            for tier in 0..<4 { copied.insert(slot * 4 + tier) }
        }
        #expect(ParityGrid.everyPair(slots: slots, tierCount: 4) == copied)
    }

    @Test func pairsSkipANilSlot() {
        let cases: [TierCase] = [
            TierCase(name: "a", slot: 0, tier: 1, marker: ""),
            TierCase(name: "b", slot: 2, tier: 0, marker: ""),
            TierCase(name: "backdrop", slot: nil, tier: 3, marker: ""),
            TierCase(name: "c", slot: 1, tier: 3, marker: ""),
            TierCase(name: "d", slot: 3, tier: 2, marker: ""),
        ]
        var wanted: Set<Int> = []
        for item in cases {
            guard let slot = item.slot else { continue }
            wanted.insert(ParityGrid.pair(slot: slot, tier: item.tier, tierCount: 4))
        }
        #expect(wanted == [1, 8, 7, 14])
        let pairs: Set<Int> = ParityGrid.pairs(cases, tierCount: 4, slot: { (item: TierCase) -> Int? in item.slot },
                                               tier: { (item: TierCase) -> Int in item.tier })
        #expect(pairs == wanted, "the nil slot is skipped: \(pairs.sorted())")
        let none: Set<Int> = ParityGrid.pairs([TierCase](), tierCount: 4,
                                              slot: { (item: TierCase) -> Int? in item.slot },
                                              tier: { (item: TierCase) -> Int in item.tier })
        #expect(none.isEmpty)
    }

    @Test func tierCasesTakeTheFirstBaseAndEveryTierInOrder() {
        let cases: [TierCase] = [
            TierCase(name: "base-a", slot: 0, tier: 0, marker: "first"),
            TierCase(name: "base-b", slot: 1, tier: 0, marker: "b"),
            TierCase(name: "base-a", slot: 0, tier: 0, marker: "second"),
        ]
        let representatives: [(className: String, base: String)] = [("x", "base-a"), ("missing", "none"),
                                                                     ("y", "base-b")]
        var calls: [String] = []
        let built: [TierCase] = ParityGrid.tierCases(
            representatives: representatives, in: cases, tiers: 1..<4,
            name: { (item: TierCase) -> String in item.name },
            make: { (base: TierCase, className: String, tier: Int) -> TierCase in
                calls.append("\(className) \(tier)")
                return TierCase(name: "\(className)-\(tier)", slot: base.slot, tier: tier, marker: base.marker)
            })
        #expect(names(built) == ["x-1", "x-2", "x-3", "y-1", "y-2", "y-3"])
        #expect(calls == ["x 1", "x 2", "x 3", "y 1", "y 2", "y 3"], "make gets the class name, then the tier")
        for index in 0..<3 {
            #expect(built[index].marker == "first", "\(built[index].name) is built on the first base-a")
            #expect(built[index].tier == index + 1)
            #expect(built[index + 3].marker == "b")
        }
        let empty: [TierCase] = ParityGrid.tierCases(
            representatives: [], in: cases, tiers: 0..<4,
            name: { (item: TierCase) -> String in item.name },
            make: { (base: TierCase, _: String, _: Int) -> TierCase in base })
        #expect(empty.isEmpty)
    }

    @Test func tierCasesAtTierZeroMayReturnTheBase() {
        // Spires and Locksmith: tiers 0 … 3, `make` returns the base itself at tier 0.
        let cases: [TierCase] = [TierCase(name: "glass-h0", slot: 0, tier: 0, marker: "glass")]
        let built: [TierCase] = ParityGrid.tierCases(
            representatives: [("glass", "glass-h0")], in: cases, tiers: 0..<4,
            name: { (item: TierCase) -> String in item.name },
            make: { (base: TierCase, className: String, tier: Int) -> TierCase in
                if tier == 0 { return base }
                return TierCase(name: "\(className)-tier\(tier)", slot: base.slot, tier: tier, marker: base.marker)
            })
        #expect(names(built) == ["glass-h0", "glass-tier1", "glass-tier2", "glass-tier3"])
        #expect(built[0] == cases[0])
    }
}
