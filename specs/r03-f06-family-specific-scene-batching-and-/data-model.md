# Data model: R03-F06

| Entity | Fields | Rules |
|---|---|---|
| `Pickable` | `id: Int`, `shape: PickShape` | id ≥ 0, unique in a query |
| `PickShape` | the cases of contracts/picking-batching-api.md | radius and width finite and > 0; samples ≥ 2; polytope with ≥ 1 face; mesh ≤ 65,536 triangles with indices in range; instances ≤ 16,384 with invertible finite models |
| `PickResult` | `id`, `instance: Int?`, `distance ≥ 0`, `point`, `normal` (unit), `kind` | `instance` only for `.instances` |
| `RenderFamily` | 4 cases (the catalog family names) | — |
| `FamilyBudget` | `family`, `tier` (0–3), `maxInstances`, `maxDrawCalls`, `maxVertices` | all > 0; 16 entries, one per (family, tier) |
| `DrawItem` | `mesh`, `models: [Mat4]`, `translucent: Bool` | mesh non-empty; models finite |
| `BatchDraw` | `item`, `instances: [Int]` | instances non-empty, each < its item's model count, count ≤ the cap |
| `BatchPlan` | `draws`, `instanceCount`, `drawCalls`, `vertexCount` | every instance appears exactly once |

Tier-0 budgets: Wave mathematics 4,096 / 48 / 262,144; Chromatic logic 2,048 / 64 / 196,608; Temporal puzzles 4,096 /
48 / 196,608; Crystal solids 8,192 / 32 / 262,144. Tiers 1–3 use ⌊tier-0 × (0.6, 0.35, 0.2)⌋ for instances and
vertices; draw calls stay the same. Vertex count of a plan = Σ over draws of `mesh.positions.count × instances.count`.
