# Contract: the shared steps of R03-G14-03

Every declaration has `///` documentation giving its range, cost and determinism; the API baseline gains exactly
these lines. Lines at most 120 characters.

## CyclicProfile+Rests.swift (VisualCoreMath, agent A)

```swift
extension CyclicProfile {
    /// The rest of a strict steepest descent from every index; nil where it teeters.
    public static func rests(_ values: [Int]) -> [Int?]
}
```

- Fewer than 3 values: `[]`. Otherwise `values.count` entries; entry i is nil when `descent(values, from: i)` teeters
  and its `rest` otherwise. Deterministic; cost O(n²) at most, one array (it may call `descent` per index).
- Tests (`CyclicProfileRestsTests`): equality with `descent` on every index of 200 seeded random rings of 3 … 24
  values in −20 … 20 (`SeededRandom` seed 0x5EED1403); a flat ring (every index rests on itself); a ring with a
  single crest that teeters; `[]` for 0, 1 and 2 values; the 24-sample membrane of spec counterexample 3 at its
  target (rests as the model gives them).

## CurriculumBandFiller.fillOne (VisualCoreSimulation, agent B)

```swift
extension CurriculumBandFiller {
    public static func fillOne<Value: Sendable>(
        band: Int, perBand: Int, position: Int, attempts: Int, seed: UInt64, seen: Set<String>,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(CurriculumFillError) -> CurriculumSlotFill<Value>
}
public struct CurriculumSlotFill<Value: Sendable>: Sendable {
    public let candidate: CurriculumCandidate<Value>   // the first accepted attempt
    public let attempt: Int                            // its attempt index
    public let rejections: [String: Int]               // the reasons of the attempts before it
}
```

- Exactly `fill`'s loop for one position: global index band · perBand + position, level seed
  `SeedDerivation.derive(seed, index:)`, attempt k seeded `derive(levelSeed, index: k)` for k in 0 ..< max(0,
  attempts); the first accepted candidate ends it. `band < 0`, `perBand < 1` or a position outside 0 ..< perBand
  throws `.shape` with that field's name (as `fill` does); no accepted attempt throws
  `.exhausted(band:level:rejections:)` with the global index and that position's counts.
- `fill` calls `fillOne` for each position; its results, errors, counts and order are unchanged.
- Tests (`CurriculumBandFillerOneTests`): `fillOne` equals the matching position of `fill` (candidate, counts) for a
  toy candidate closure over 3 bands × 4 positions; the accepted attempt index; exhaustion; negative index; and the
  existing `CurriculumBandFillerTests` pass unchanged.
