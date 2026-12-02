# Contract: picking and batching API (VisualCoreScenes, R03-F06)

All new types live in VisualCoreScenes and are `Sendable` and `Equatable`. Every public declaration carries `///`
documentation giving its range, tolerance and cost.

## ScenePicker.swift

```swift
public enum PickShape: Sendable, Equatable {
    case sphere(center: Vec3, radius: Double)
    case box(min: Vec3, max: Vec3)
    case capsule(a: Vec3, b: Vec3, radius: Double)
    case tube(CurveSamples, radius: Double)            // union of capsules over consecutive samples
    case ribbon(CurveSamples, width: Double)           // the triangles of Mesh.ribbon(samples, width: .constant(width))
    case polytope(ExactPolytope)                        // slab clipping over its faces' half-spaces
    case mesh(Mesh)                                     // bounds early-out, then every triangle
    case instances(Mesh, models: [Mat4])                // the result names the instance index
}

public struct Pickable: Sendable, Equatable {
    public let id: Int
    public let shape: PickShape
    public init(id: Int, shape: PickShape)
}

public enum PickKind: String, Sendable, Equatable { case geometric, screenFallback }

public struct PickResult: Sendable, Equatable {
    public let id: Int
    public let instance: Int?
    public let distance: Double     // ≥ 0, along the ray
    public let point: Vec3
    public let normal: Vec3         // unit; for a ray starting inside, the reversed ray direction
    public let kind: PickKind
}

public enum ScenePickError: Error, Sendable, Equatable {
    case tooManyPickables(count: Int, limit: Int)       // instances count one each; limit 4,096
    case duplicateId(Int)
    case invalidShape(id: Int, reason: String)          // non-finite, radius/width ≤ 0, < 2 samples, empty polytope,
                                                        // empty mesh, index out of range, > 65,536 triangles,
                                                        // > 16,384 instances
    case singularModel(id: Int, instance: Int)
    case touchRadius(Double)                            // < 22 or non-finite
    case viewport                                       // non-finite or ≤ 0, or a matrix that cannot be inverted
}

public enum ScenePicker {
    public static let maxPickables = 4_096
    public static let maxTriangles = 65_536
    public static let maxInstances = 16_384
    public static let minimumTouchRadius = 22.0         // equals HandlePicker.minimumTouchRadius
    public static func pick(ray: Ray3, among pickables: [Pickable]) throws(ScenePickError) -> PickResult?
    public static func pick(touch: Vec2, viewport: Vec2, viewProjection: Mat4, among pickables: [Pickable],
                            touchRadius: Double = minimumTouchRadius) throws(ScenePickError) -> PickResult?
}
```

Rules:

- **Validation:** every pickable is validated before any test, in input order, and the first failure throws.
- **Nearest hit:** the result is the nearest geometric hit. Distances within 1e-9 · max(1, d) count as equal; then the
  lower id wins, then the lower instance.
- **Touch query:**
  - The ray comes from `ScreenProjection.ray(through:viewport:inverseViewProjection:)`.
  - If the ray hits nothing geometrically, the screen fallback runs over capsules, tubes and ribbons. It picks the
    smallest projected centre-line distance within `touchRadius`; ties go to the lower id.
  - A fallback result's `point` is the centre-line point nearest the touch, and its `distance` is that point's
    distance from the ray origin.
  - A centre-line point behind the camera is skipped.
- **Missed taps:** an empty list, or a tap that hits nothing and matches no fallback, returns `nil`.

## BatchPlanner.swift

```swift
public enum RenderFamily: String, CaseIterable, Sendable, Codable {
    case waveMathematics = "Wave mathematics", chromaticLogic = "Chromatic logic",
         temporalPuzzles = "Temporal puzzles", crystalSolids = "Crystal solids"
}

public struct FamilyBudget: Sendable, Equatable, Codable {
    public let family: RenderFamily
    public let tier: Int                 // 0…3
    public let maxInstances: Int
    public let maxDrawCalls: Int
    public let maxVertices: Int
    public init(family: RenderFamily, tier: Int, maxInstances: Int, maxDrawCalls: Int,
                maxVertices: Int) throws(BatchPlanError)
    public static let round3: [FamilyBudget]          // 16 entries, family-major, tier 0…3
    public static func round3(_ family: RenderFamily, tier: Int) throws(BatchPlanError) -> FamilyBudget
}

public struct DrawItem: Sendable, Equatable {
    public let mesh: Mesh
    public let models: [Mat4]
    public let translucent: Bool
    public init(mesh: Mesh, models: [Mat4], translucent: Bool = false)
}

public struct BatchDraw: Sendable, Equatable {
    public let item: Int
    public let instances: [Int]
}

public struct BatchPlan: Sendable, Equatable {
    public let draws: [BatchDraw]
    public let instanceCount: Int
    public let drawCalls: Int
    public let vertexCount: Int
}

public enum BatchPlanError: Error, Sendable, Equatable {
    case invalidBudget(String)                         // tier outside 0…3, or a maximum ≤ 0
    case unknownBudget(family: RenderFamily, tier: Int)
    case invalidItem(item: Int, reason: String)        // empty mesh, non-finite model, no models
    case cap(Int)                                       // the renderer cap is ≤ 0
    case overBudget(family: RenderFamily, tier: Int, quantity: String, value: Int, limit: Int)
}

public enum BatchPlanner {
    public static let defaultCap = 16_384              // equals InstancedMeshRenderer.maxInstances (asserted in a test)
    public static func plan(_ items: [DrawItem], view: Mat4, budget: FamilyBudget,
                            cap: Int = defaultCap) throws(BatchPlanError) -> BatchPlan
}
```

Rules:

- **Opaque items** come first, in item order. Each item's instances are split into consecutive chunks of at most `cap`.
- **Translucent instances** from all items are sorted together by the view-space z of `view · model · bounds.center`,
  using `InstanceOrder.backToFront` (ties keep item order, then instance order). Runs of the same item are merged into
  one draw, which is split again by `cap`.
- **Budget check:** `overBudget` names the first quantity exceeded, checked in the order instances, then draw calls,
  then vertices.
- **Empty input:** an empty item list gives an empty plan.
