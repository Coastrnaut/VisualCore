# Contract L3: tick-coded trail ribbon (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/CurveMeshes+Ticks.swift` (built; agent C). Requirements:
FR-R04F04-006, -007, -010, -011; SC-R04F04-003, -005. Research G5, G6, G9.

```swift
extension Mesh {
    public static func tickRibbon(_ positions: [Vec3], width: RibbonWidth, initialNormal: Vec3? = nil,
                                  budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
// internal, in CurveSampler.swift (lead; installed before agent C's file)
extension CurveSamples {
    static func mergeTolerance(_ positions: [Vec3]) -> Double                      // 1e-9 × (1 + extent)
    static func coincide(_ a: Vec3, _ b: Vec3, tolerance: Double) -> Bool          // per component, ≤
    static func runs(_ positions: [Vec3]) -> [ClosedRange<Int>]                    // index runs, in order
}
```

## Behaviour

- **`runs`** is the drop rule of `CurveSamples.init` moved out unchanged. A run starts at its kept position and takes
  every following position that coincides with that kept position, not with the previous one. The init keeps
  `positions[run.lowerBound]` of each run, so its results do not change (the lead's edit).
- **`tickRibbon`**, T = `positions.count`:
  1. `CurveSamples(positions: positions, closed: false)` on the full list, then `runs(positions)`; both use one rule,
     so the counts agree;
  2. `.perSample` widths are reduced to the width at each run's last tick;
  3. `Mesh.ribbon(samples, width:, initialNormal:, budget:)`;
  4. texture v of vertices 2k and 2k + 1 becomes `Double(run.upperBound) / Double(T - 1)`; u stays 0 and 1.
- The last run ends at tick T − 1, so the last v is exactly 1, and v grows strictly.
- The ribbon is open and one-sided, as `Mesh.ribbon`: `MeshRenderer` culls its back.

## Refusals (no mesh)

1. T < 2: `.invalidInput`;
2. a non-finite position, or fewer than 2 distinct positions: `CurveSamples`' `.invalidInput`;
3. a `.perSample` count other than T: `.invalidInput`;
4. a `.perSample` value that is not finite and positive at **any** tick, also one inside a rest that no vertex uses:
   `.invalidInput`;
5. what `Mesh.ribbon` refuses: a bad constant width or a non-finite `initialNormal` (`.invalidInput`), and
   2 · runs vertices or 6 · (runs − 1) indices above the budget (`.budget`).

## Fixture

Positions by tick: (0, 0, 0), (1, 0, 0), (1, 0, 0), (1, 0, 0), (2, 1, 0), (3, 1, 0), (3, 1, 0), (4, 2, 1).

- Runs (0), (1–3), (4), (5–6), (7); v 0, 3/7, 4/7, 6/7, 1; 10 vertices; 24 indices; `validate()` reports no problem.
- Texture stream digest `3e02dbbab275269d4270c99d5944be3f40caf613ba8af904f3e391053e4a98b4`.

| Case | Full mesh digest |
|---|---|
| width 0.25, default normal (SC-R04F04-003) | `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6` |
| width 0.25, initial normal (0, 0, 1) | `8012d4b8354621289d95beb66acc121f9ca320172b872df49be362f3c83c1646` |
| widths 0.1, 0.2 … 0.8 by tick, initial normal (0, 0, 1) | `4464907078296204b0982f981dbd4f86bda8dc6c3b40960c34bb66c68290d31d` |

Each was computed by `model/r04f04_ribbon_check.py` and by the scratch build, with equal results (research G5).
The installed builder gives the same values on the host, iOS 27.2 and iOS 26.5 (`suite-ticks`, `scenes-27-x`,
`scenes-26-x`).

## Tests

`Packages/VisualCore/Tests/VisualCoreScenesTests/TickRibbonTests.swift` (agent C, 10 tests):
- the four digests, runs, v values, counts and validation;
- positions, normals and indices equal `Mesh.ribbon` over the distinct positions, bit for bit;
- a rest at the start (v of the first pair is its last resting tick ÷ (T − 1)) and at the end (v = 1);
- a slow drift of steps below the tolerance: the run ends when the drift from the kept position passes it;
- at least 4 refusals: T = 1, never moving, width count, a non-finite position; also a zero width inside a rest and the
  budget one vertex or one index short;
- `CurveSamples` itself after the move: a closed record still drops a last position equal to the first.
