# Contract: MeshOutline.star (VisualCoreScenes, lifted by R03-G22-04)

Status: installed (2026-12-26; def7a1188). `git grep` finds no `func star` in `Packages/VisualCore/Sources` at the base
`c74441056`. Clarify Q4 decides the lift.

## 1. API

New file `Packages/VisualCore/Sources/VisualCoreScenes/MeshOutline+Star.swift`:

```swift
extension MeshOutline {
    /// The counter-clockwise outline of a star with `points` tips: 2 · `points` corners at equal angles from π ÷ 2, the
    /// first at radius `outer`, then `inner` and `outer` in turn.
    ///
    /// Exactly `polar(radii: [outer, inner] × points, samples: 1, from: Double.pi / 2)`.
    /// Range: 2 points or more; finite, positive radii. Cost: O(points). Deterministic: equal inputs give bit-equal
    /// points. - Throws: `.invalidInput`, for fewer than 2 points, or from `polar` for a radius.
    public static func star(points: Int, outer: Double, inner: Double) throws(MeshError) -> [Vec2]
}
```

- `points` below 2 is refused before a list is made, so a negative number never reaches `reserveCapacity`.
- `outer` need not be the larger radius; the function does not order them.
- The radii list is made by appending `outer`, then `inner`, `points` times, as both callers do today. The angles
  come from `polar` alone.

## 2. API baseline

| Item | Value |
|---|---|
| Lines added to `docs/api/visualcore-public-api.txt` | 1 |
| Lines removed | 0 |
| Declarations | 6,591 before, 6,592 after (predicted; the file has one header line more) |
| New line | `VisualCoreScenes \| func \| public static func star(points: Int, outer: Double, inner: Double) throws(MeshError) -> [Vec2]` |

Another gate may lift something first. The proof is then the delta +1 / −0, not the total: row `api-delta` prints it.
`check_public_api.py` alone passes with any delta once the baseline has been rewritten.

## 3. Callers

| Caller | Today | After |
|---|---|---|
| Photon Orchard `leafMesh`, `Scene/PhotonOrchardSceneCompiler.swift:423` | a loop appends `leafOuter` 0.40 and `leafInner` 0.18 five times, then `polar` | `try MeshOutline.star(points: leafLobes, outer: leafOuter, inner: leafInner)` |
| Color Vaults `beaconOutline`, dark star, `Scene/ColorVaultsSceneCompiler.swift:329` | a loop appends `glyphRadius * radius` and `starInner * radius` four times, then `polar` | `try MeshOutline.star(points: 4, outer: glyphRadius * radius, inner: starInner * radius)` |
| Moire Observatory's star cap | new | `try MeshOutline.star(points: 5, outer: 0.26, inner: 0.11)` |

- Both old callers pass the same numbers in the same order to the same `polar` call, so each outline is bit-equal and
  no pin moves. `po-unchanged`, `cv-unchanged`, `po-pins` and `cv-pins` prove it.
- Only three of the ten pins hold a star: po-061 (3 leaves), po-081 (4 leaves) and cv-081 (a dark target). The other
  seven would pass with a wrong star. The rest is proved by the bit-equal test of §5 and by each game's own check of
  every star vertex over its 100 levels, within 1e-9.
- The seven-step reference regression runs on the forwarded sources; its second chunk runs in a clone, which rows
  `clone-equal-vc` and `clone-equal-vcr` compare with the repository first.
- The third caller does not exist before the scene is installed; row `star-third-caller` (25a) shows it then.
- Both edits are in one commit. No public line of either game changes (424 and, since R03-G16-07, 536 declarations).
- The test loop at PhotonOrchardSceneTests.swift:944 stays: it is the independent side of that game's check.

## 4. Other copies of the shape (listed, not changed)

| Place | Why it is not a caller |
|---|---|
| Harmonic Archipelago's crown (HarmonicArchipelagoSceneCompiler.swift:174–187, its test and MeshOutlinePolarTests) | the first corner has its own key radius and the start angle is a turn; it already uses `polar`; the game is packaged |
| Harmonic Bridges' goal star (HarmonicBridgesSceneGeometry.swift:497–501) | round two; its own order of operations from π ÷ 4, so forwarding could change last bits |
| Crystal Quarry's star (CrystalQuarryShaders.swift:310, :561) | a distance function in GLSL |
| MeshShapeTests.swift:102, private `star(_:)` | a test's own input; it stays independent of the code under test |

## 5. Tests: `MeshOutlineStarTests` (host)

- `starIsTheAlternatingPolarOutline`: for (5, 0.40, 0.18), (4, 0.30, 0.12), (5, 0.26, 0.11) and (2, 1, 0.5) the points
  are bit-equal to an inline loop with `polar`; 2 · points corners; the first is at angle π ÷ 2.
- `starPrismsAreClosed`: extruded, 5 points give 60 / 36 and 4 points 48 / 28 vertices and triangles, closed, with a
  positive volume.
- `starRefusesBadInput`: points 1, 0 and −1; each radius 0, negative, NaN and infinite.
