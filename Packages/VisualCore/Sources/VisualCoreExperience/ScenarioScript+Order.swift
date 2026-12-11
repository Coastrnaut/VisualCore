// ScenarioScript+Order — feature R03-G08-10 T-R03G0810-008 (agent C) (research R2 C4, C5; FR-R03G0810-012;
// contract specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience").
// Two picks the round-three scenario scripts copied, lifted as pure statics so no further game copies them:
//
//   C4 stablySorted       Gradient Locksmith's `wheelOrderTurns` (GradientLocksmithScenarios.swift 312–322, by
//                         wheel) and Bessel Fountain's `slotDialOrderSteps` (BesselFountainScenarios.swift 379–393,
//                         by slot, then the mode dial before the level dial): moves tagged with their index, sorted
//                         by an integer key list lexicographically, ties by index; Phase Prism keys by (kind, index);
//   C5 firstUnsolvedPair  the pair pick of B2 `failOnFirstUnsolvedPair` (ScenarioScript+Pairs.swift): the first pair
//                         whose move applies and leaves the level unsolved; B2 calls it, and Phase Prism's open-ended
//                         Failure analog uses it without `spendAndFail`.
//
// Both are pure and hold no script state; the game keeps its key and its judge. Compiles only under DEBUG or
// VISUALCORE_AUTOMATION, as `ScenarioScript` does.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

extension ScenarioScript {
    /// `moves` sorted by `key` lexicographically (a shorter key that is a prefix sorts first), moves with equal keys
    /// in their original order (C4, Gradient Locksmith's `wheelOrderTurns` keyed `[wheel]` and Bessel Fountain's
    /// `slotDialOrderSteps` keyed `[slot, mode 0 / level 1]`). The output is a permutation of `moves`: nothing is
    /// dropped or duplicated. `key` is called once per move. Pure.
    ///
    /// Cost: O(n log n · k) for n moves and keys of length k. Deterministic: the same moves and key give the same
    /// list.
    public static func stablySorted<Move>(_ moves: [Move], by key: (Move) -> [Int]) -> [Move] {
        var keyed: [(index: Int, key: [Int], move: Move)] = []
        keyed.reserveCapacity(moves.count)
        for (index, move) in moves.enumerated() {
            keyed.append((index: index, key: key(move), move: move))
        }
        let sorted: [(index: Int, key: [Int], move: Move)] = keyed.sorted {
            (lhs: (index: Int, key: [Int], move: Move), rhs: (index: Int, key: [Int], move: Move)) -> Bool in
            lhs.key != rhs.key ? lhs.key.lexicographicallyPrecedes(rhs.key) : lhs.index < rhs.index
        }
        return sorted.map { (item: (index: Int, key: [Int], move: Move)) -> Move in item.move }
    }

    /// The first pair whose move applies and leaves the level unsolved (`solvesAfter(pair.move) == false`); nil when
    /// none does (C5, the pick of B2 `failOnFirstUnsolvedPair`, which marks the script broken on nil). A nil from
    /// `solvesAfter`, a move that does not apply, and a true, a move that solves, skip the pair; the pairs after the
    /// one returned are not judged. Pure.
    ///
    /// Cost: O(pairs · judge), at most one `solvesAfter` per pair. Deterministic.
    public static func firstUnsolvedPair<Move>(_ pairs: [(move: Move, back: Move)],
                                               solvesAfter: (Move) -> Bool?) -> (move: Move, back: Move)? {
        pairs.first(where: { (pair: (move: Move, back: Move)) -> Bool in
            solvesAfter(pair.move) == false
        })
    }
}
#endif
