# Contract L4: loft between two loops (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/MeshShapes+Loft.swift` (new, proposed; agent D). Requirements:
FR-R04F04-008, -009, -010, -011; SC-R04F04-004, -005. Research G7, G9.

```swift
extension Mesh {
    public static func loft(lower: [Vec3], upper: [Vec3], closed: Bool,
                            budget: MeshBudget = .default) throws(MeshError) -> Mesh
}
```

## Behaviour

- n points per loop, q quads: q = n when `closed`, else n − 1. Quad k takes a = lower[k], b = lower[(k + 1) mod n],
  c = upper[(k + 1) mod n], d = upper[k].
- It appends four own vertices a, b, c, d with the normal `(b - a).cross(d - a).normalized`, the texture coordinates
  (u₀, 0), (u₁, 0), (u₁, 1), (u₀, 1) and the triangles (a, b, c), (a, c, d).
- lengths[0] = 0 and lengths[k + 1] = lengths[k] + |lower[(k + 1) mod n] − lower[k]|. Then u₀ = lengths[k] ÷ lengths[q]
  and u₁ = lengths[k + 1] ÷ lengths[q], but exactly 1 for the last quad.
- The wall has no caps. It faces outward when (b − a) × (d − a) points away from the volume; the caller chooses the
  loop direction. `MeshRenderer` culls the inside.

## Refusals (in this order, no mesh)

1. different counts: `.invalidInput`;
2. n < 2, or n < 3 when `closed`: `.invalidInput`;
3. a non-finite point: `.invalidInput`;
4. 4 · q vertices or 6 · q indices above the budget: `.budget`;
5. a quad in which either triangle has no area: |(b − a) × (d − a)| or |(c − a) × (d − a)| is 0 or not finite:
   `.invalidInput` naming the quad.

Check 5 is wider than FR-R04F04-009's wording. When the **upper** loop shrinks to one point, the documented quad normal
has length 1, so a check of that normal alone accepts the pyramid clarification Q4 refuses, with triangles
(a, c, d) of zero area. The second product catches it (research G7; spec amendment A1).

## Fixtures

| Loops | Vertices / indices | Digest |
|---|---|---|
| closed frustum: lower (−1, 0, −1), (−1, 0, 1), (1, 0, 1), (1, 0, −1); upper the same at half size, y = 2 | 16 / 24 | `45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158` |
| open band: lower (0, 0, 0), (1, 0, 0), (2, 0, 0.5); upper the same at y = 1 | 8 / 12 | `8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2` |

## Tests

`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshLoftTests.swift` (agent D):
- the two digests, counts and `validate()`; all 4 frustum normals point away from the y axis;
- the texture corners: u 0 at the first vertex, exactly 1 at the last quad's end, v 0 and 1;
- an open loft of 2 points gives one quad;
- at least 5 refusals: different counts, 1 point open, 2 points closed, a non-finite point, the apex at the upper loop;
  also the apex at the lower loop, a repeated point in either loop, and the budget one vertex short.
