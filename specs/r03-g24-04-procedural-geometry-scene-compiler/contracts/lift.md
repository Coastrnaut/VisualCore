# Contract: six shared pieces (R03-G24-04, spec C10 and Q5, lead ruling of 2026-12-27)

Status: planned (2026-12-27). Callers read at `37037af35`. All names below are (new). The six pieces land in this gate's
own VisualCore commit with their tests, the API baseline and both games' forwards, before any scene code enters the
working tree, followed by this gate's own reference regression. No window is shared with another gate, and only one
VisualCore change is open among all gates: the window ends when the reference rows are green (order: plan R4). If
another gate landed a piece first, its part is dropped and the row `lift-names` proves the name. R03-G25-04 (its C1 and
C9) builds on this commit. Corrected at tasks, 2026-12-27: window rule, N, the row `documented-decls-gl`. Corrected at
analyze, 2026-12-27: N (A1).

Path prefixes: `SF` = `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundry`, `GL` =
`Packages/ExperiencesRound03/GeodeLocksmith/Core/GeodeLocksmith`.

## L1 — `CurriculumBandAssembly.assemble(…, stamped:)` (VisualCoreSimulation, CurriculumBandAssembly.swift)

```swift
extension CurriculumBandAssembly {
    /// `assemble` whose generated values are stamped with the slot and the accepted attempt they came from.
    public static func assemble<Value: Sendable, Failure: CurriculumFillFailure>(
        band: Int, shapeCount: Int, perBand: Int, authored: Int, authoredCount: Int, attempts: Int, seed: UInt64,
        as failure: Failure.Type,
        check: (_ index: Int, _ seen: inout Set<String>) throws(Failure) -> Value,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>,
        stamped: (_ value: Value, _ slot: Int, _ attempt: Int) -> Value
    ) throws(Failure) -> CurriculumBandAssembled<Value>
}
```

- It calls the existing `assemble`. Its candidate closure starts at slot `max(0, authored)`, attempt 0. A success passes
  `stamped(value, slot, attempt)` on with order, fingerprint and key unchanged, then slot + 1 and attempt 0. A rejection
  adds 1 to attempt and is returned unchanged. Checked values are never stamped.
- **Both callers** hold this closure word for word: `SFCompiler.swift:115`, `GLCompiler.swift:624`. There is no
  difference to bridge. Each passes `value.placed(slot:attempt:)`; `Accepted.placed` stays.
- Other round-three compilers count the same way. They are left alone; a later gate of each game may adopt it.

## L2 — `HexSymmetry.facetIndex(_:)` and `images(of:shift:)` (VisualCoreMath, HexSymmetry.swift)

```swift
extension HexSymmetry {
    /// The index of the image of facet normal `index` in ring order (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1).
    public func facetIndex(_ index: Int) -> Int
    /// The images of `cells`, each moved by `shift` afterwards, sorted row-major.
    public func images(of cells: [HexCell], shift: HexCell = .origin) -> [HexCell]
}
```

- `facetIndex`: the index is wrapped to 0 … 5, then (index + turns) mod 6, mirrored (2 − index + turns) mod 6. The model
  checks all 72 pairs on 49 cells each: no difference. A test compares it with `formImage`.
- **Where the callers differ**: Snowflake Foundry asks for the image of a whole bounds list (`SFCompiler.swift:627`);
  Geode Locksmith for one index, and an index outside 0 … 5 comes back unchanged (`GLCompiler.swift:539`). One index
  serves both: Snowflake Foundry writes `result[symmetry.facetIndex(i)] = bounds[i]`; Geode Locksmith keeps its range
  guard and forwards, so its test (GeodeLocksmithCompilerTests.swift:882) is unchanged.
- `images`: Snowflake Foundry shifts (`SFCompiler.swift:659`); Geode Locksmith does not, and wants `[q, r]` pairs
  (`GLCompiler.swift:562`). The default shift and a mapping in `imagePairs` serve that; the order is the same `<`.

## L3 — `CurriculumDocument.standsInPlace(bands:perBand:idPrefix:place:)` (VisualCoreSimulation, CurriculumStore.swift)

```swift
extension CurriculumDocument {
    /// Whether every stored entry stands in its place: entry count, band, index and level id.
    public func standsInPlace(
        bands: Int, perBand: Int, idPrefix: String,
        place: (_ entry: Entry) -> (index: Int, band: Int, level: StoredJSONValue)
    ) -> Bool
}
```

- True exactly when `bands` ≥ 0, `perBand` ≥ 1, there are bands · perBand entries and for each position p: index = p,
  band = p ÷ perBand, and the level is an object whose `id` is the string `CurriculumText.levelID(prefix:index:)` of p.
  False, never a trap, when bands · perBand does not fit an `Int` (`multipliedReportingOverflow`). With `bands` 0 it is
  true for no entries.
- **Both callers** hold the same checks: `SFCurriculum.swift:515`, `GLCurriculum.swift:552`. They test all bands first,
  then indices and ids; the lift tests entry by entry. Every refusal is `.resource`, so the order cannot be seen. A
  `Bool` keeps the error type out: `guard document.standsInPlace(…) else { throw .resource }`. `checkPlaces` and
  `storedID` go.

## L4 — `CurriculumRepair.locked` (VisualCoreSimulation, CurriculumRepair.swift)

```swift
extension CurriculumRepair {
    /// `initial` with locks added until the probe is settled, each at the place that leaves the fewest solutions.
    public static func locked(
        _ initial: [Int], maxRounds: Int, mostLocked: Int,
        probe: (_ locks: [Int]) -> Result<CurriculumProbe, CurriculumRejection>,
        variables: (_ locks: [Int]) -> [(place: Int, lock: Int)]
    ) -> Result<[Int], CurriculumRejection>
}
```

- It runs the existing `repaired` and remembers goal and solutions of the last ambiguous probe. A round refuses when
  `locks.count` ≥ `mostLocked`. Otherwise it looks, in order, at the variables whose `place` differs between competitor
  and goal, counts the solutions that agree with the goal there, takes the first with the fewest, and returns the locks
  with that `lock` added, ascending. No such variable: refused. Refusals are `repaired`'s "ambiguous".
- `variables` maps a place of the goal vector to the lock that fixes it. Range: every `place` indexes the goal and every
  solution. The rounds made are `result.count − initial.count`, because each round adds one lock.

| Difference | Snowflake Foundry (`SFCompiler.swift:404`) | Geode Locksmith (`GLCompiler.swift:319`) | Served by |
|---|---|---|---|
| solutions | counted once, filtered by the locks | counted again per lock set | the caller's `probe` |
| settled | at most one left | exactly one (none is ambiguous) | the caller's `probe` |
| goal vector | the dials free after the prelocks, fixed | normal, offset, then the free rings: shorter every round | `probe` returns it per round |
| place → lock | place p → that dial; locked dials stay listed | place 2 + p → free ring p | `variables` |
| fewer than two free | allowed | refused | `variables` returns `[]` |

A dial that Snowflake Foundry has locked already never differs from the goal, since every remaining solution agrees
there, so no lock is added twice. Counting inside `solutions` gives its old number: they are the rules that agree with
the current locks.

## L5 — `HexLayout` (VisualCoreScenes, new file HexLayout.swift)

```swift
/// The fixed world layout of the axial hexagonal lattice: one step is one world unit, q runs east, r north-east.
public enum HexLayout {
    /// The world distance of neighbouring rows: √3 ÷ 2.
    public static let rowStep: Double
    /// The world point of `cell`: origin + (q + r ÷ 2, 0, −r · √3 ÷ 2).
    public static func point(_ cell: HexCell, origin: Vec3) -> Vec3
    /// The world point of the axial place (`q`, `r`), also between cells, by the same formula.
    public static func point(q: Double, r: Double, origin: Vec3) -> Vec3
    /// The unit world direction of `HexCell.directions[index]`, `index` wrapped to 0 … 5.
    public static func direction(_ index: Int) -> Vec3
}
```

- **This is the interface R03-G25-04 asks for, letter for letter**: `HexLayout.point(cell, origin: Vec3.zero)` at its
  one call site needs no change, and its row `lift-in-head` (`enum HexLayout`) holds.
- x = origin.x + (q + r ÷ 2), z = origin.z − r · `rowStep`; `rowStep` is `3.0.squareRoot() / 2`. The cell 0.0 at the
  zero origin gives z = +0, not −0.
- **Snowflake Foundry** passes `Vec3(−cx, 0, cr · rowStep)` and adds the height of each shape itself. For all 26,520
  legal moulds cx is a multiple of ¼ and cr of ½ (model), so x is exact. z has at most three roundings. Its walls stand
  at offset 7/8, between cells, so the second `point` is needed.
- Both scenes are the first callers, so nothing is forwarded.

## L6 — `ProjectedCoverage.nearest(_:viewProjection:size:)` (VisualCoreScenes, new file ProjectedCoverage+Nearest.swift)

```swift
#if DEBUG || VISUALCORE_AUTOMATION
extension ProjectedCoverage {
    /// Per pixel (row by row from the top) the index of the mesh and of its triangle that is nearest at the pixel's
    /// centre, −1 where nothing is; the first mesh, then the first triangle, wins a tie.
    public static func nearest(_ meshes: [Mesh], viewProjection: Mat4,
                               size: Int) -> (meshes: [Int], triangles: [Int])
    /// Internal: calls `visit` for every pixel centre inside a triangle of `mesh`, triangles in order.
    static func visitInside(_ mesh: Mesh, viewProjection: Mat4, size: Int,
                            visit: (_ pixel: Int, _ triangle: Int, _ depth: Double) -> Void)
}
#endif
```

It is guarded like its neighbour `ProjectedCoverage+Exclusive.swift`: test support, never in a Release app.
VisualCoreTestSupport cannot hold it, because that target does not depend on VisualCoreScenes (Package.swift:36).

**The private copies, compared literally.** There are four, not three. All are iOS look tests under
`Packages/ExperiencesRound03/<game>/ExperienceTests/<game>LitStillTests.swift`:

| Copy | Same in all four | Its own |
|---|---|---|
| Pendulum Timeglass `front`, :225 | projection with clip w > 1e-9, y turned at the vertex | all pieces at once, separate depth list, `contested` within 2e-6 |
| Time-Lock Labyrinth `raster`, :320 | skip a triangle with a vertex behind the eye or doubled area ≤ 1e-12 | adds one piece to samples, `contested` |
| Phase Garden `raster`, :406 | barycentric u, v, s ≥ 0 at the centre, both windings; depth linear on screen, start 1, "less" wins | petals: front faces only, behind the opaque point left out, counted |
| Aurora Geode `raster`, :315 | perspective-correct position and normal | a visitor: the caller keeps the depth |

- `nearest` is the common part with depth start 1 and "less". It returns indices only; that is all both hexagonal scenes
  need. The shape inside a part follows from the triangle index.
- Limits: `size` is in `ProjectedCoverage.sizeRange` (1 … 4,096), else a precondition stops, as in `mask`. A point whose
  computed depth is 1 or more is dropped; on a face exactly on the far plane that depth is 1 only within rounding, so
  some of its pixels may stay. There is no near clip, but a triangle with a vertex behind the eye is skipped whole. No mesh gives −1 everywhere. Both lists hold size · size values.
- Position, normal, `contested` and face culling are left out. The visitor is Aurora Geode's form without them. A later
  gate that lets the four copies forward would extend it and make it public. **The recorded copies are not edited
  here.**
- The union of `nearest`'s pixels should equal `mask` of the same meshes when all lie before the far plane; `mask` has
  no depth limit. The two use different arithmetic for the inside test, so an edge exactly through a pixel centre may
  differ; the test uses shapes without such an edge.

## Forwards and what must not change

| File | Edit |
|---|---|
| `SFCompiler.swift` | `compileBand` calls L1 (the two counters go); `repaired` calls L4; `imageBounds` uses `facetIndex`; `imageCells` goes, its callers use `images` |
| `SFCurriculum.swift` | `built` calls L3; `checkPlaces` and `storedID` go |
| `GLCompiler.swift` | `compileDetailed` calls L1; `repaired` calls L4; `normalImage` keeps its guard and forwards; `imagePairs` maps `images` |
| `GLCurriculum.swift` | `built` calls L3; `checkPlaces` and `storedID` go |

No public line of either game changes (205 and 198 declarations; the row `documented-decls-gl` compares the 198 line by
line, the count 270 = 205 + 65 is read at the end) and no test file of either game changes. Unchanged
pins: catalog digests `b1f46071…` and `e18d068d…`, both curriculum files, rejection counts, fingerprints and replay
digests (182 and 191 tests).

## API baseline and tests

`check_public_api.py` gains **10** lines (N → N + 10; N is 6,686, read on 2026-12-27): Math 2, Simulation 2
(`standsInPlace`, `locked`), Scenes 6 (`HexLayout`, `rowStep`, two `point`, `direction`, `nearest`). The new
`assemble` adds none, because
the script counts equal first lines of a module once.

| Suite | New tests |
|---|---|
| `HexSymmetryTests` | `facetIndexMatchesFormImage` (12 × 6), `facetIndexWraps`, `imagesAreSortedAndShifted` |
| `CurriculumBandAssemblyTests` | `stampedValuesCarrySlotAndAttempt` (a scripted candidate with rejections), `stampedEqualsPlainApartFromTheStamp`, `checkedValuesAreNotStamped` |
| `CurriculumLiftTests` | `placesHold`, `everyMisplacementIsRefused` (count, band, index, id, missing id, level that is no object, product out of range), `lockedTakesTheFewestLeft`, `lockedTakesTheFirstOnATie`, `lockedRefuses` (rounds spent, most locked, no variable, no difference), `lockedKeepsAProbeFailure` |
| `HexLayoutTests` (new file) | `originIsPlusZero`, `neighboursAreOneApart`, `placeEqualsCell`, `originMovesEveryPoint`, `directionsMatchTheRing` |
| `ProjectedCoverageTests` | `nearestCoversTheMask`, `nearestTakesTheNearerMesh`, `nearestKeepsTheFirstOnATie`, `nearestNamesTheTriangle`, `nearestSkipsATriangleBehindTheEye` (and one beyond the far plane) |

22 tests. `Packages/VisualCore/README.md` gets one paragraph.
