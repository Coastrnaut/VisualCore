# Contract: shared start draw and competitor pick (R03-G09-03, agent A; adoption by the lead)

Every public declaration has `///` documentation giving its range, cost and determinism. No `catch let … as` on a
typed-throws call. Lines at most 120 characters. Game-free: integer vectors and closures only.

## VisualCoreSimulation addition

```swift
// CurriculumDraw.swift
/// The game-free draw steps the curriculum compilers shared (research D1): a start drawn around a hidden target on
/// domain-index vectors, and the first competing solution of a refutation certificate.
public enum CurriculumDraw {
    public static func start(target: [Int], sizes: [Int], halfWidths: [Int], moves: ClosedRange<Int>,
                             tries: Int, random: inout SeededRandom, distance: ([Int]) -> Int?,
                             solves: ([Int]) -> Bool) -> [Int]?
    public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]?
}
```

### `start`

- **Input checks, before any random draw (nil, no state consumed):** `target`, `sizes` and `halfWidths` of equal
  length; every size ≥ 1; every half width ≥ 0; every target index in `0 ..< size`; `tries` ≥ 1. An empty vector is
  valid (every draw equals the target, so the result is nil after `tries` tries without a random call).
- **Per try (`tries` at most):** for each variable i in order, `shift = random.int((-halfWidths[i])...halfWidths[i])`
  and index `((target[i] + shift) % sizes[i] + sizes[i]) % sizes[i]`; then, in this order: a draw equal to `target`
  is skipped; a draw for which `solves` is true is skipped; a draw whose `distance` is nil or outside `moves` is
  skipped; otherwise the draw is returned.
- **Determinism and cost:** the same arguments and generator state give the same result and leave the same state;
  at most `tries · sizes.count` random calls (each `SeededRandom.int`, rejection-sampled) and `tries` calls of each
  closure. `solves` is not called for a draw equal to the target; `distance` only for a draw that passed both skips.
- **Closures:** non-escaping; `distance` is the game's own dial distance between the draw and the target (nil when
  the game refuses the draw); `solves` the game's judgement of the draw.

### `competitor`

- The first element of `solutions` (in the given order, for a certificate its entry order) that differs from `goal`;
  nil when there is none. No length check (a vector of another length differs and is returned; the caller converts it
  and refuses it, as Phase Prism's conversion does). Cost O(solutions · length); deterministic.

### Tests (`CurriculumDrawTests`, agent A)

- Each input refusal returns nil and leaves the generator state unchanged (compare with a copy).
- A fixed seed gives a pinned draw and a pinned generator state afterwards; the same inputs twice agree.
- Skip order: a closure counter shows `solves` is never called for a draw equal to the target and `distance` never
  for a solving draw; a draw at distance outside `moves` is skipped; nil after `tries` with counters equal to tries.
- Cyclic wrap: a target index 0 with shift −1 gives size − 1; half width 0 keeps the index (the call still draws).
- Equivalence with a hand-written loop of Phase Prism's form (the pre-lift body, written in the test over plain
  vectors) on 1,000 seeded cases with mixed sizes 2 … 24 and half widths 0 … 6: identical results and states.
- `competitor`: the first other solution; nil for all-goal or empty; order kept; a shorter vector returned.

## Phase Prism adoption (lead)

- `PhasePrismCompiler.drawStart(_:target:moves:random:)` keeps its signature and becomes: the target's
  `domainVector` (nil → return nil, never the case for a draft), the sizes and half widths (`phaseOffset` 2 for a
  chamber, `count / 2` for a harmonic), `CurriculumDraw.start(..., tries: startTries, ...)` with `distance` =
  `PhasePrismCrystal.setting(level, values:)` then `dialSteps(level, from:to: target)` and `solves` = that setting's
  `judge == .solved`; the vector returned becomes the setting through `PhasePrismCrystal.setting(_:values:)`.
- `PhasePrismCompiler.competitor(_:goal:solutions:)` keeps its signature and becomes
  `CurriculumDraw.competitor(goal:solutions:).flatMap { PhasePrismCrystal.setting(level, values: $0) }`.
- Proof: `PhasePrismCoreTests` unchanged and passing (resource byte equality per band, digest pin
  `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279`, the probe), then
  `check_package_manifest.py --experience r03-g08.phase-prism --write` in the same commit (the compiler's hash moves;
  the curriculum digest does not).

## API baseline lines (expected, `scripts/check_public_api.py --update`)

```text
VisualCoreSimulation | enum | public enum CurriculumDraw
VisualCoreSimulation | func | public static func competitor(goal: [Int], solutions: [[Int]]) -> [Int]?
```

The third new line is `VisualCoreSimulation | func | ` followed by the first source line of `start`:
`public static func start(target: [Int], sizes: [Int], halfWidths: [Int], moves: ClosedRange<Int>,`.

The baseline records the first source line of a declaration, so the line break of `start` must stay after
`moves: ClosedRange<Int>,` as shown above. No other baseline line changes.
