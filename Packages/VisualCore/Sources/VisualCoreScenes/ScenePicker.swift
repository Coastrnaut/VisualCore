// ScenePicker.swift — feature R03-F06 T-R03F06-004 (FR-R03F06-001 to FR-R03F06-004, FR-R03F06-007, FR-R03F06-008;
// SC-R03F06-001 to SC-R03F06-003, SC-R03F06-006; clarifications 2–4; research D1–D4; contract
// specs/r03-f06-family-specific-scene-batching-and-/contracts/picking-batching-api.md). One shared CPU picker for
// the Round 3 families: a world ray (or a touch unprojected through a view-projection) against spheres, boxes,
// capsules, tubes and ribbons from sampled curves, exact convex polytopes, meshes and instance lists. The nearest
// geometric hit wins (distances within 1e-9 · max(1, d) are equal; then the lower id, then the lower instance). A
// touch that hits nothing falls back to the thin shapes' projected centre lines within the touch radius (at least
// 22 points). Pure, deterministic `Double` arithmetic; no spatial index (at most 4,096 pickables per query).
import VisualCoreMath

/// The geometry of one pickable, in world coordinates (instances: the mesh in model space plus one model matrix per
/// instance).
///
/// Range: every coordinate finite; radius and width finite and > 0; meshes with 1…65,536 triangles and indices in
/// range; instance lists with 1…16,384 invertible finite models. Validated by ``ScenePicker`` before any test.
public enum PickShape: Sendable, Equatable {
    /// A solid sphere; tested with `Ray3.intersect(sphereCenter:radius:)`. Cost: O(1).
    case sphere(center: Vec3, radius: Double)
    /// A solid axis-aligned box (`min` ≤ `max` on every axis); tested with `Ray3.intersect(boxMin:boxMax:)`.
    /// Cost: O(1).
    case box(min: Vec3, max: Vec3)
    /// A solid capsule: every point within `radius` of the segment `a`–`b` (`a == b` is a sphere). Analytic test: the
    /// infinite cylinder's quadratic clipped to the segment plus the two end spheres. Cost: O(1).
    case capsule(a: Vec3, b: Vec3, radius: Double)
    /// The union of capsules of `radius` over consecutive samples (and the closing pair of a closed record): exact
    /// for round joints. Cost: O(n) for n samples.
    case tube(CurveSamples, radius: Double)
    /// The two-sided triangles of `Mesh.ribbon(samples, width: .constant(width))`. Cost: one ribbon build at
    /// validation, then O(n) triangle tests.
    case ribbon(CurveSamples, width: Double)
    /// A solid exact convex polytope, tested by slab clipping over its faces' half-spaces converted exactly to
    /// `Double` (a zero-volume polygon, which has only its two opposite faces, is tested against the triangles of
    /// `PolytopeMeshes.mesh`). Cost: O(F) for F faces.
    case polytope(ExactPolytope)
    /// The two-sided triangles of a mesh, after an early-out against its bounds. Cost: O(T) for T triangles.
    case mesh(Mesh)
    /// One mesh drawn with several model matrices; the result names the instance index. Each instance maps the ray
    /// into model space with the model's inverse and maps the hit back. Cost: O(I · T).
    case instances(Mesh, models: [Mat4])
}

/// A shape with a caller-chosen identifier, the unit a pick returns.
///
/// Range: `id` ≥ 0 and unique within one query. Cost: O(1) to build; validation happens in ``ScenePicker``.
public struct Pickable: Sendable, Equatable {
    /// The identifier returned in ``PickResult/id``; ≥ 0, unique in a query.
    public let id: Int
    /// The geometry to test.
    public let shape: PickShape

    /// A pickable `shape` named `id`. Cost: O(1); nothing is checked until a pick.
    public init(id: Int, shape: PickShape) {
        self.id = id
        self.shape = shape
    }
}

/// How a pick result was found.
public enum PickKind: String, Sendable, Equatable {
    /// The ray hit the shape's surface (or started inside it).
    case geometric
    /// No geometric hit; the touch lay within the touch radius of a thin shape's projected centre line.
    case screenFallback
}

/// The picked pickable, where and how it was hit.
///
/// Range: `distance` ≥ 0 along the ray; `normal` has unit length and faces against the ray (`normal · direction`
/// ≤ 0). Tolerance: within 1e-6 · max(1, distance) of the brute-force references of the tests.
public struct PickResult: Sendable, Equatable {
    /// The ``Pickable/id`` of the picked pickable.
    public let id: Int
    /// The instance index for ``PickShape/instances(_:models:)``, nil for every other shape.
    public let instance: Int?
    /// Distance from the ray origin to ``point``, ≥ 0; 0 for a ray starting inside a solid.
    public let distance: Double
    /// The hit point in world space: on the ray for a geometric hit, on the centre line for a screen fallback.
    public let point: Vec3
    /// Unit surface normal facing the ray; for a ray starting inside and for a screen fallback, the reversed ray
    /// direction.
    public let normal: Vec3
    /// Whether the hit is geometric or a screen fallback.
    public let kind: PickKind
}

/// Why a pick was refused; nothing is tested once a refusal is found.
public enum ScenePickError: Error, Sendable, Equatable {
    /// More than ``ScenePicker/maxPickables`` pickables, each instance of an instance list counting as one; `count`
    /// is the total of the whole list.
    case tooManyPickables(count: Int, limit: Int)
    /// The id appears more than once (reported at its second occurrence).
    case duplicateId(Int)
    /// The shape (or the id) of pickable `id` is unusable; `reason` is one of the fixed texts of ``ScenePicker``
    /// (non-finite value, radius or width not positive, fewer than 2 samples, empty polytope, empty mesh, index out of
    /// range, more than 65,536 triangles, more than 16,384 instances, …).
    case invalidShape(id: Int, reason: String)
    /// The model matrix of `instance` in pickable `id` cannot be inverted.
    case singularModel(id: Int, instance: Int)
    /// The touch radius is below ``ScenePicker/minimumTouchRadius`` (22 points) or not finite.
    case touchRadius(Double)
    /// The viewport is not finite and positive, or the view-projection is not finite or cannot be inverted.
    case viewport
}

/// The shared picker: nearest geometric hit of a ray, and a touch query with a screen-space fallback for thin shapes.
///
/// Every pickable is validated, in input order, before any test; the first failure throws. Pure and deterministic:
/// equal inputs give equal results on every platform. Cost: O(Σ shape cost) per query, no allocation beyond the
/// validated copies (ribbon meshes, polytope planes, inverse models).
public enum ScenePicker {
    /// The most pickables one query accepts: 4,096, each instance of an instance list counting as one.
    public static let maxPickables = 4_096
    /// The most triangles one mesh, ribbon or instance mesh may have: 65,536.
    public static let maxTriangles = 65_536
    /// The most models one instance list may have: 16,384 (`InstancedMeshRenderer.maxInstances`).
    public static let maxInstances = 16_384
    /// The smallest accepted touch radius in screen points: 22 (equals `HandlePicker.minimumTouchRadius`).
    public static let minimumTouchRadius = 22.0

    /// Reason text: the id is negative.
    static let reasonNegativeId = "id is negative"
    /// Reason text: a coordinate or matrix element is NaN or infinite.
    static let reasonNonFinite = "non-finite value"
    /// Reason text: a box minimum lies above its maximum on some axis.
    static let reasonInvertedBox = "box minimum above maximum"
    /// Reason text: a radius is not finite and positive.
    static let reasonRadius = "radius is not finite and positive"
    /// Reason text: a ribbon width is not finite and positive.
    static let reasonWidth = "width is not finite and positive"
    /// Reason text: a curve record has fewer than 2 samples.
    static let reasonSamples = "fewer than 2 samples"
    /// Reason text: the polytope is empty or has no face.
    static let reasonEmptyPolytope = "empty polytope"
    /// Reason text: the mesh has no triangle.
    static let reasonEmptyMesh = "empty mesh"
    /// Reason text: the index count is not a multiple of 3.
    static let reasonIndexCount = "index count is not a multiple of 3"
    /// Reason text: an index is not below the position count.
    static let reasonIndexRange = "index out of range"
    /// Reason text: more than ``maxTriangles`` triangles.
    static let reasonTriangles = "more than 65,536 triangles"
    /// Reason text: more than ``maxInstances`` models.
    static let reasonInstances = "more than 16,384 instances"
    /// Reason text: an instance list without models.
    static let reasonNoInstances = "no instances"
    /// Reason text prefix: `Mesh.ribbon` refused the samples (its message follows).
    static let reasonRibbon = "ribbon could not be built: "

    /// Two distances within this factor times max(1, d) count as equal.
    static let tieTolerance = 1e-9

    /// The nearest geometric hit of `ray` among `pickables`, or nil for an empty list or a miss.
    ///
    /// Distances within 1e-9 · max(1, d) count as equal; then the lower id wins, then the lower instance. A ray that
    /// starts inside a sphere, box, capsule, tube or polytope hits it at distance 0 with the point at the origin and
    /// the normal −direction. Range: any finite ray (``Ray3`` guarantees it). Tolerance: within 1e-6 · max(1, d) of
    /// the brute-force references. Cost: O(Σ shape cost); a mesh pays O(T) after its bounds early-out.
    /// - Throws: ``ScenePickError`` for the first invalid pickable in input order, then
    ///   ``ScenePickError/tooManyPickables(count:limit:)`` when the total exceeds ``maxPickables``.
    public static func pick(ray: Ray3, among pickables: [Pickable]) throws(ScenePickError) -> PickResult? {
        let prepared: [Prepared] = try validate(pickables)
        return nearest(ray, pickables, prepared)
    }

    /// The pickable under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points), seen
    /// through `viewProjection` (GL clip depth −1 … 1).
    ///
    /// The ray comes from `ScreenProjection.ray(through:viewport:inverseViewProjection:)`; a touch outside the
    /// viewport (its edges are inside) or a non-finite touch gives nil. The nearest geometric hit wins as in
    /// ``pick(ray:among:)``. Only when nothing is hit, capsules, tubes and ribbons whose projected centre line
    /// (segments between consecutive samples) passes within `touchRadius` of the touch are candidates: the smallest
    /// screen distance wins (equal within 1e-9 · max(1, d): the lower id), a segment with an endpoint behind the camera
    /// (clip w ≤ 0) is skipped, the point is the centre-line point that projects to the screen point nearest the
    /// touch (perspective-correct), the distance is its distance from the ray origin, the normal is −direction and
    /// the kind ``PickKind/screenFallback``.
    ///
    /// Range: `touchRadius` finite ≥ 22; viewport finite and positive; `viewProjection` finite and invertible.
    /// Cost: one 4 × 4 inverse plus ``pick(ray:among:)``, plus O(S) projections for S centre-line segments when the
    /// fallback runs.
    /// - Throws: ``ScenePickError/touchRadius(_:)``, then ``ScenePickError/viewport``, then the refusals of
    ///   ``pick(ray:among:)``.
    public static func pick(touch: Vec2, viewport: Vec2, viewProjection: Mat4, among pickables: [Pickable],
                            touchRadius: Double = minimumTouchRadius) throws(ScenePickError) -> PickResult? {
        guard touchRadius.isFinite, touchRadius >= minimumTouchRadius else { throw .touchRadius(touchRadius) }
        guard viewport.isFinite, viewport.x > 0, viewport.y > 0 else { throw .viewport }
        guard isFinite(viewProjection), let inverse = viewProjection.inverse, isFinite(inverse) else {
            throw .viewport
        }
        let prepared: [Prepared] = try validate(pickables)
        guard let ray = ScreenProjection.ray(through: touch, viewport: viewport,
                                             inverseViewProjection: inverse) else { return nil }
        if let hit = nearest(ray, pickables, prepared) { return hit }
        return fallback(ray, touch: touch, viewport: viewport, viewProjection: viewProjection,
                        pickables: pickables, radius: touchRadius)
    }

    // MARK: - Validation

    /// A triangle list ready for ray tests, with its bounds widened by a relative 1e-9.
    struct TriangleSet: Sendable {
        let positions: [Vec3]
        let indices: [UInt32]
        let low: Vec3
        let high: Vec3
    }

    /// A polytope face plane n · x ≤ d in `Double` (exact conversion of the reduced integers) and its unit normal.
    struct FacePlane: Sendable {
        let normal: Vec3
        let offset: Double
        let unit: Vec3
    }

    /// The validated, test-ready form of each shape.
    enum Prepared: Sendable {
        case sphere(Vec3, Double)
        case box(Vec3, Vec3)
        case capsule(Vec3, Vec3, Double)
        case tube([Vec3], closed: Bool, radius: Double)
        case triangles(TriangleSet)
        case polytope([FacePlane])
        case instances(TriangleSet, models: [Mat4], inverses: [Mat4])
    }

    /// Validates every pickable in input order and returns the prepared shapes. Cost: O(Σ shape size).
    static func validate(_ pickables: [Pickable]) throws(ScenePickError) -> [Prepared] {
        var prepared: [Prepared] = []
        prepared.reserveCapacity(pickables.count)
        var seen: Set<Int> = []
        var total: Int = 0
        for pickable in pickables {
            let id: Int = pickable.id
            guard id >= 0 else { throw .invalidShape(id: id, reason: reasonNegativeId) }
            guard !seen.contains(id) else { throw .duplicateId(id) }
            seen.insert(id)
            let shape: Prepared = try prepare(pickable.shape, id: id)
            if case .instances(_, let models, _) = shape { total += models.count } else { total += 1 }
            prepared.append(shape)
        }
        guard total <= maxPickables else { throw .tooManyPickables(count: total, limit: maxPickables) }
        return prepared
    }

    /// Validates one shape. Cost: O(shape size).
    static func prepare(_ shape: PickShape, id: Int) throws(ScenePickError) -> Prepared {
        switch shape {
        case let .sphere(center, radius):
            guard center.isFinite else { throw .invalidShape(id: id, reason: reasonNonFinite) }
            guard radius.isFinite, radius > 0 else { throw .invalidShape(id: id, reason: reasonRadius) }
            return .sphere(center, radius)
        case let .box(low, high):
            guard low.isFinite, high.isFinite else { throw .invalidShape(id: id, reason: reasonNonFinite) }
            guard low.x <= high.x, low.y <= high.y, low.z <= high.z else {
                throw .invalidShape(id: id, reason: reasonInvertedBox)
            }
            return .box(low, high)
        case let .capsule(a, b, radius):
            guard a.isFinite, b.isFinite else { throw .invalidShape(id: id, reason: reasonNonFinite) }
            guard radius.isFinite, radius > 0 else { throw .invalidShape(id: id, reason: reasonRadius) }
            return .capsule(a, b, radius)
        case let .tube(samples, radius):
            try checkSamples(samples, id: id)
            guard radius.isFinite, radius > 0 else { throw .invalidShape(id: id, reason: reasonRadius) }
            return .tube(samples.positions, closed: samples.isClosed, radius: radius)
        case let .ribbon(samples, width):
            try checkSamples(samples, id: id)
            guard width.isFinite, width > 0 else { throw .invalidShape(id: id, reason: reasonWidth) }
            let mesh: Mesh
            do {
                mesh = try Mesh.ribbon(samples, width: .constant(width))
            } catch {
                throw .invalidShape(id: id, reason: reasonRibbon + "\(error)")
            }
            return .triangles(try triangleSet(mesh, id: id))
        case let .polytope(polytope):
            guard !polytope.isEmpty, !polytope.faces.isEmpty else {
                throw .invalidShape(id: id, reason: reasonEmptyPolytope)
            }
            // A solid has at least 4 faces; a zero-volume polygon keeps only its two opposite faces, whose planes do
            // not bound it, so it is tested against its faceted mesh instead.
            if polytope.faces.count < 4 { return .triangles(try triangleSet(PolytopeMeshes.mesh(polytope), id: id)) }
            var planes: [FacePlane] = []
            planes.reserveCapacity(polytope.faces.count)
            for face in polytope.faces {
                let n: Vec3 = Vec3(Double(face.plane.a), Double(face.plane.b), Double(face.plane.c))
                planes.append(FacePlane(normal: n, offset: Double(face.plane.d), unit: n.normalized))
            }
            return .polytope(planes)
        case let .mesh(mesh):
            return .triangles(try triangleSet(mesh, id: id))
        case let .instances(mesh, models):
            guard !models.isEmpty else { throw .invalidShape(id: id, reason: reasonNoInstances) }
            guard models.count <= maxInstances else { throw .invalidShape(id: id, reason: reasonInstances) }
            let set: TriangleSet = try triangleSet(mesh, id: id)
            var inverses: [Mat4] = []
            inverses.reserveCapacity(models.count)
            for index in 0..<models.count {
                let model: Mat4 = models[index]
                guard isFinite(model) else { throw .invalidShape(id: id, reason: reasonNonFinite) }
                guard let inverse = model.inverse, isFinite(inverse) else {
                    throw .singularModel(id: id, instance: index)
                }
                inverses.append(inverse)
            }
            return .instances(set, models: models, inverses: inverses)
        }
    }

    /// Checks a curve record's sample count and positions (`CurveSamples` already guarantees both).
    static func checkSamples(_ samples: CurveSamples, id: Int) throws(ScenePickError) {
        guard samples.positions.count >= 2 else { throw .invalidShape(id: id, reason: reasonSamples) }
        for p in samples.positions where !p.isFinite { throw .invalidShape(id: id, reason: reasonNonFinite) }
    }

    /// Validates a mesh's triangles and returns it with widened bounds. Cost: O(V + T).
    static func triangleSet(_ mesh: Mesh, id: Int) throws(ScenePickError) -> TriangleSet {
        guard !mesh.indices.isEmpty else { throw .invalidShape(id: id, reason: reasonEmptyMesh) }
        guard mesh.indices.count % 3 == 0 else { throw .invalidShape(id: id, reason: reasonIndexCount) }
        guard mesh.indices.count / 3 <= maxTriangles else { throw .invalidShape(id: id, reason: reasonTriangles) }
        let count: Int = mesh.positions.count
        for index in mesh.indices where Int(index) >= count {
            throw .invalidShape(id: id, reason: reasonIndexRange)
        }
        for p in mesh.positions where !p.isFinite { throw .invalidShape(id: id, reason: reasonNonFinite) }
        guard case let .box(low, high) = mesh.bounds else { throw .invalidShape(id: id, reason: reasonEmptyMesh) }
        let extent: Double = max(abs(low.x), abs(low.y), abs(low.z), abs(high.x), abs(high.y), abs(high.z))
        let pad: Double = 1e-9 * (1 + extent)
        let widen: Vec3 = Vec3(pad, pad, pad)
        return TriangleSet(positions: mesh.positions, indices: mesh.indices, low: low - widen, high: high + widen)
    }

    /// True when all 16 elements of `m` are finite.
    static func isFinite(_ m: Mat4) -> Bool {
        let columns: [Vec4] = [m.c0, m.c1, m.c2, m.c3]
        for c in columns where !(c.x.isFinite && c.y.isFinite && c.z.isFinite && c.w.isFinite) { return false }
        return true
    }

    // MARK: - Geometric tests

    /// A ray hit inside the picker (`RayHit3`'s initialiser is internal to VisualCoreMath).
    struct Hit {
        let distance: Double
        let point: Vec3
        let normal: Vec3
        init(distance: Double, point: Vec3, normal: Vec3) {
            self.distance = distance
            self.point = point
            self.normal = normal
        }
        init(_ hit: RayHit3) {
            self.init(distance: hit.distance, point: hit.point, normal: hit.normal)
        }
    }

    /// A hit of one pickable (and instance) before it becomes a result.
    struct Candidate {
        let id: Int
        let instance: Int?
        let hit: Hit
    }

    /// True when `a` beats `b`: a smaller distance, or an equal one (within 1e-9 · max(1, d)) and a lower id, then a
    /// lower instance.
    static func precedes(_ a: Candidate, _ b: Candidate) -> Bool {
        let scale: Double = max(1, max(a.hit.distance, b.hit.distance))
        if abs(a.hit.distance - b.hit.distance) <= tieTolerance * scale {
            if a.id != b.id { return a.id < b.id }
            return (a.instance ?? -1) < (b.instance ?? -1)
        }
        return a.hit.distance < b.hit.distance
    }

    /// The nearest candidate over all prepared shapes, as a geometric result.
    static func nearest(_ ray: Ray3, _ pickables: [Pickable], _ prepared: [Prepared]) -> PickResult? {
        var best: Candidate?
        for index in 0..<prepared.count {
            guard let candidate = hit(ray, id: pickables[index].id, prepared[index]) else { continue }
            if let current = best, !precedes(candidate, current) { continue }
            best = candidate
        }
        guard let winner = best else { return nil }
        return PickResult(id: winner.id, instance: winner.instance, distance: winner.hit.distance,
                          point: winner.hit.point, normal: winner.hit.normal, kind: .geometric)
    }

    /// The hit of `ray` with one prepared shape.
    static func hit(_ ray: Ray3, id: Int, _ shape: Prepared) -> Candidate? {
        switch shape {
        case let .sphere(center, radius):
            let offset: Vec3 = ray.origin - center
            if offset.dot(offset) <= radius * radius { return Candidate(id: id, instance: nil, hit: inside(ray)) }
            guard let h = ray.intersect(sphereCenter: center, radius: radius).map(Hit.init) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .box(low, high):
            guard let h = ray.intersect(boxMin: low, boxMax: high).map(Hit.init) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .capsule(a, b, radius):
            guard let h = capsuleHit(ray, a, b, radius) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .tube(points, closed, radius):
            guard let h = tubeHit(ray, points, closed: closed, radius: radius) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .triangles(set):
            guard let h = trianglesHit(ray, set) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .polytope(planes):
            guard let h = polytopeHit(ray, planes) else { return nil }
            return Candidate(id: id, instance: nil, hit: h)
        case let .instances(set, models, inverses):
            var best: Candidate?
            for index in 0..<models.count {
                guard let h = instanceHit(ray, set, model: models[index], inverse: inverses[index]) else { continue }
                let candidate: Candidate = Candidate(id: id, instance: index, hit: h)
                if let current = best, !precedes(candidate, current) { continue }
                best = candidate
            }
            return best
        }
    }

    /// The hit of a ray starting inside a solid: distance 0, the origin, the reversed direction.
    static func inside(_ ray: Ray3) -> Hit {
        Hit(distance: 0, point: ray.origin, normal: -ray.direction)
    }

    /// The squared distance from `p` to the segment `a`–`b` (a point when `a == b`). Cost: O(1).
    static func segmentDistanceSquared(_ p: Vec3, _ a: Vec3, _ b: Vec3) -> Double {
        let axis: Vec3 = b - a
        let w: Vec3 = p - a
        let length2: Double = axis.dot(axis)
        let u: Double = length2 > 0 ? min(1, max(0, w.dot(axis) / length2)) : 0
        let gap: Vec3 = w - axis * u
        return gap.dot(gap)
    }

    /// Analytic ray–capsule test: an origin within `radius` of the segment hits at distance 0; otherwise the nearer
    /// of the cylinder body's entry (the smaller root of the infinite cylinder's quadratic, kept when it lies on the
    /// segment's span) and the end spheres' entries. Cost: O(1).
    static func capsuleHit(_ ray: Ray3, _ a: Vec3, _ b: Vec3, _ radius: Double) -> Hit? {
        let o: Vec3 = ray.origin, d: Vec3 = ray.direction
        if segmentDistanceSquared(o, a, b) <= radius * radius { return inside(ray) }
        var best: Hit?
        let ba: Vec3 = b - a, oa: Vec3 = o - a
        let baba: Double = ba.dot(ba)
        if baba > 0 {
            let bard: Double = ba.dot(d), baoa: Double = ba.dot(oa)
            let rdoa: Double = d.dot(oa), oaoa: Double = oa.dot(oa)
            let qa: Double = baba - bard * bard
            if qa > 1e-12 * baba {
                let qb: Double = baba * rdoa - baoa * bard
                let qc: Double = baba * oaoa - baoa * baoa - radius * radius * baba
                let h: Double = qb * qb - qa * qc
                if h >= 0 {
                    let t: Double = (-qb - h.squareRoot()) / qa
                    let y: Double = baoa + t * bard
                    if t >= 0, y >= 0, y <= baba {
                        let p: Vec3 = o + d * t
                        let n: Vec3 = (p - (a + ba * (y / baba))).normalized
                        let facing: Vec3 = n.dot(d) > 0 ? -n : n
                        best = Hit(distance: t, point: p, normal: facing.length > 0 ? facing : -d)
                    }
                }
            }
        }
        for center in [a, b] {
            guard let h = ray.intersect(sphereCenter: center, radius: radius).map(Hit.init) else { continue }
            if let current = best, h.distance >= current.distance { continue }
            best = h
        }
        return best
    }

    /// The union of capsules over consecutive points (and the closing pair when `closed`). Cost: O(n).
    static func tubeHit(_ ray: Ray3, _ points: [Vec3], closed: Bool, radius: Double) -> Hit? {
        var best: Hit?
        let segments: Int = closed ? points.count : points.count - 1
        for i in 0..<segments {
            let a: Vec3 = points[i], b: Vec3 = points[(i + 1) % points.count]
            guard let h = capsuleHit(ray, a, b, radius) else { continue }
            if let current = best, h.distance >= current.distance { continue }
            best = h
            if h.distance == 0 { break }
        }
        return best
    }

    /// Bounds early-out, then the nearest of every triangle (the first on an exact tie). Cost: O(T).
    static func trianglesHit(_ ray: Ray3, _ set: TriangleSet) -> Hit? {
        guard ray.intersect(boxMin: set.low, boxMax: set.high) != nil else { return nil }
        var best: Hit?
        var k: Int = 0
        while k + 2 < set.indices.count {
            let a: Vec3 = set.positions[Int(set.indices[k])]
            let b: Vec3 = set.positions[Int(set.indices[k + 1])]
            let c: Vec3 = set.positions[Int(set.indices[k + 2])]
            k += 3
            guard let h = ray.intersect(triangle: a, b, c).map(Hit.init) else { continue }
            if let current = best, h.distance >= current.distance { continue }
            best = h
        }
        return best
    }

    /// Slab clipping over the face half-spaces n · x ≤ d: entering planes raise the entry, exiting planes lower the
    /// exit; a ray parallel to a plane and outside it misses. An origin inside every half-space hits at distance 0.
    /// The normal is the entering face's unit normal (the lowest face index on an exact tie). Cost: O(F).
    static func polytopeHit(_ ray: Ray3, _ planes: [FacePlane]) -> Hit? {
        var enter: Double = -Double.infinity, exit: Double = Double.infinity
        var entering: Int = -1
        for index in 0..<planes.count {
            let plane: FacePlane = planes[index]
            let denom: Double = plane.normal.dot(ray.direction)
            let num: Double = plane.offset - plane.normal.dot(ray.origin)
            let scale: Double = plane.normal.length
            if abs(denom) <= 1e-12 * scale {
                if num < 0 { return nil }
                continue
            }
            let t: Double = num / denom
            if denom < 0 {
                if t > enter { enter = t; entering = index }
            } else if t < exit {
                exit = t
            }
        }
        let slack: Double = 1e-12 * max(1, abs(enter), abs(exit))
        if enter > exit + slack || exit < 0 { return nil }
        if entering < 0 || enter <= 0 { return inside(ray) }
        return Hit(distance: enter, point: ray.origin + ray.direction * enter, normal: planes[entering].unit)
    }

    /// One instance: the ray mapped into model space with `inverse` (origin as a point, direction as a vector), the
    /// mesh hit there, the point mapped back with `model`; the world distance is measured from the world origin and
    /// the normal is the inverse-transpose image of the model-space normal, facing the world ray. Cost: O(T).
    static func instanceHit(_ ray: Ray3, _ set: TriangleSet, model: Mat4, inverse: Mat4) -> Hit? {
        let localOrigin: Vec3 = inverse.applyPoint(ray.origin)
        let localDirection: Vec3 = inverse.applyVector(ray.direction)
        guard let local = Ray3(origin: localOrigin, direction: localDirection),
              let h = trianglesHit(local, set) else { return nil }
        let world: Vec3 = model.applyPoint(h.point)
        guard world.isFinite else { return nil }
        let distance: Double = (world - ray.origin).length
        let n: Vec3 = h.normal
        let mapped: Vec3 = Vec3(inverse.c0.xyz.dot(n), inverse.c1.xyz.dot(n), inverse.c2.xyz.dot(n)).normalized
        var normal: Vec3 = mapped.dot(ray.direction) > 0 ? -mapped : mapped
        if normal.length == 0 || !normal.isFinite { normal = -ray.direction }
        return Hit(distance: distance, point: ray.origin + ray.direction * distance, normal: normal)
    }

    // MARK: - Screen fallback

    /// The centre-line segments of a thin shape (capsule, tube, ribbon), nil for every other shape.
    static func centreLine(_ shape: PickShape) -> [(Vec3, Vec3)]? {
        let samples: CurveSamples
        switch shape {
        case let .capsule(a, b, _): return [(a, b)]
        case let .tube(curve, _): samples = curve
        case let .ribbon(curve, _): samples = curve
        default: return nil
        }
        let points: [Vec3] = samples.positions
        let count: Int = samples.isClosed ? points.count : points.count - 1
        var segments: [(Vec3, Vec3)] = []
        segments.reserveCapacity(max(0, count))
        for i in 0..<max(0, count) { segments.append((points[i], points[(i + 1) % points.count])) }
        return segments
    }

    /// The screen-space fallback over thin shapes (see ``pick(touch:viewport:viewProjection:among:touchRadius:)``).
    /// Cost: O(S) projections for S centre-line segments.
    static func fallback(_ ray: Ray3, touch: Vec2, viewport: Vec2, viewProjection: Mat4, pickables: [Pickable],
                         radius: Double) -> PickResult? {
        var best: (id: Int, screen: Double, point: Vec3)?
        for pickable in pickables {
            guard let segments = centreLine(pickable.shape) else { continue }
            var own: (screen: Double, point: Vec3)?
            for (a, b) in segments {
                guard let pa = ScreenProjection.project(a, viewProjection: viewProjection, viewport: viewport),
                      let pb = ScreenProjection.project(b, viewProjection: viewProjection, viewport: viewport)
                else { continue }
                let span: Vec2 = pb.point - pa.point
                let length2: Double = span.dot(span)
                let u: Double = length2 > 0 ? min(1, max(0, (touch - pa.point).dot(span) / length2)) : 0
                let screen: Double = (touch - (pa.point + span * u)).length
                guard screen.isFinite, screen <= radius else { continue }
                if let current = own, screen >= current.screen { continue }
                let wa: Double = (viewProjection * Vec4(a, 1)).w
                let wb: Double = (viewProjection * Vec4(b, 1)).w
                let denominator: Double = (1 - u) * wb + u * wa
                let s: Double = denominator > 0 ? u * wa / denominator : u
                own = (screen, a + (b - a) * s)
            }
            guard let found = own else { continue }
            if let current = best {
                let scale: Double = max(1, max(found.screen, current.screen))
                if abs(found.screen - current.screen) <= tieTolerance * scale {
                    if pickable.id >= current.id { continue }
                } else if found.screen > current.screen {
                    continue
                }
            }
            best = (pickable.id, found.screen, found.point)
        }
        guard let winner = best else { return nil }
        return PickResult(id: winner.id, instance: nil, distance: (winner.point - ray.origin).length,
                          point: winner.point, normal: -ray.direction, kind: .screenFallback)
    }
}
