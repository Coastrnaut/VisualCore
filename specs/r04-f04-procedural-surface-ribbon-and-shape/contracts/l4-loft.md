# Contract L4: loft between two loops (VisualCoreScenes)

File: `Packages/VisualCore/Sources/VisualCoreScenes/MeshShapes+Loft.swift` (built; agent D). Requirements:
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
5. a lower loop whose length lengths[q] is not finite: `.invalidInput`. Finite points about 1e155 or more apart
   overflow it, and u would be ∞ ÷ ∞. This check is mandatory in the source: nothing after it catches the case when the
   other side is short. The compiled prototype of the plan lacked it; the installed source has it;
6. a quad in which either triangle has no area: |(b − a) × (d − a)| or |(c − a) × (d − a)| is 0 or not finite:
   `.invalidInput` naming the quad.

Check 6 needs both products (FR-R04F04-009, amendment A1). When the **upper** loop shrinks to one point, the documented
quad normal has length 1, so a check of that normal alone accepts the pyramid clarification Q4 refuses, with triangles
(a, c, d) of zero area. The second product catches it (research G7).

Documented limits of the result:
- The normal is unit within rounding while |(b − a) × (d − a)| lies in 1e-150 … 1e150; far below that its square loses
  digits. No Round 4 scene comes near either end.
- Check 6 refuses exactly zero area. `Mesh.validate` is stricter: it reports triangles of at most 1e-12 × the squared
  bounds diagonal, so a nearly collapsed loop is built and then reported.
- The normal is that of the triangle (a, b, d). In a quad that is not flat, the triangle (a, c, d) is lit with it too.

## Fixtures

| Loops | Vertices / indices | Digest |
|---|---|---|
| closed frustum: lower (−1, 0, −1), (−1, 0, 1), (1, 0, 1), (1, 0, −1); upper the same at half size, y = 2 | 16 / 24 | `45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158` |
| open band: lower (0, 0, 0), (1, 0, 0), (2, 0, 0.5); upper the same at y = 1 | 8 / 12 | `8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2` |

## Tests

`Packages/VisualCore/Tests/VisualCoreScenesTests/MeshLoftTests.swift` (agent D, 8 tests):
- the two digests, counts and `validate()`; all 4 frustum normals point away from the y axis;
- the texture corners: u 0 at the first vertex, exactly 1 at the last quad's end, v 0 and 1;
- an open loft of 2 points gives one quad;
- at least 5 refusals: different counts, 1 point open, 2 points closed, a non-finite point, the apex at the upper loop;
  also the apex at the lower loop, a repeated neighbour in either loop, and the budget one vertex short;
- the length overflow (refusal 5): the open loft with lower (0, 0, 0), (1e160, 0, 0), (2e160, 0, 0) and upper the same
  at y = 1e-7 throws `.invalidInput`. At height 1e-7 both area products are finite (about 1e153), so only refusal 5 can
  throw. At height 1 the products overflow too, refusal 6 throws, and a missing refusal 5 would go unseen.
