// MoireFootprint — feature R03-G22-05 T-R03G2205-008 (agent B) (FR-R03G2205-005, 009; plan P4; contract
// specs/r03-g22-05-glsl-lighting-and-post-processing-v/contracts/look.md, block B6). The CPU picture of a lit scene at
// rest: per pixel centre the front opaque shape, with a depth test, its class, position and normal. Test support only:
// it is compiled in debug and automation builds, and a release build has no trace of it.
//
// A shape is one run of a part's codes after `MoireShading.moved`, so a star's mast and its cap are two shapes. Frame
// and verdict carry no code and are one shape each. Of a grating only the tag is drawn: bars and balls are blended by a
// rule per pixel, which the caller evaluates. Faces that turn away are culled, as the lit drawing does. The file knows
// no expected number.
#if DEBUG || VISUALCORE_AUTOMATION
import MoireObservatoryCore
import VisualCoreMath
import VisualCoreScenes

/// The front opaque shape of every pixel centre of a scene at rest, with a depth test. Rows run top down, as in a still
/// image. Of the gratings only the tags are drawn.
///
/// Range: any compiled snapshot of its level. Cost: O(vertices of the shapes near the boxes + covered pixels). Pure and
/// deterministic: no GPU state, clock or random source.
struct MoireFootprint {
    /// One run of a part: what its pixels need to be shaded.
    struct Shape {
        /// The state of the part at rest.
        let state: MoirePartState
        /// The code of the run; 0 for a part without codes.
        let code: Int
        /// The place of the run in its part, from 0: star j has the mast 2 j and the cap 2 j + 1.
        let number: Int
        /// The twin's class of the run.
        let surface: MoireSurface
    }

    /// The front point of one pixel centre.
    struct Sample {
        /// The index in `shapes`; −1 where the backdrop shows, −2 outside the boxes.
        let shape: Int
        /// The world position; zero without a shape.
        let position: Vec3
        /// The interpolated normal, not normalised; zero without a shape.
        let normal: Vec3
    }

    /// The width in pixels.
    let width: Int
    /// The height in pixels.
    let height: Int
    /// Every shape in part and run order, also those that no pixel shows.
    let shapes: [Shape]
    /// The samples, row-major, `width` per row, rows top down: `width` · `height` of them.
    let samples: [Sample]

    /// The footprint of `snapshot`, seen as `view` sees it.
    ///
    /// `boxes` limits the work to closed pixel ranges (y counted from the top; parts outside the view are ignored);
    /// nil takes the whole view. Range: `snapshot` compiled from `level`. Cost: as the type's. Deterministic.
    /// - Throws: `MoireLookError.codes(part:)` for a part that cannot be coded, or with a triangle that joins two runs.
    init(snapshot: MoireSceneSnapshot, level: MoireObservatoryLevel, look: MoireLook, view: MoireView,
         boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)]? = nil) throws {
        let kept: Set<MoirePoint> = MoirePartCodes.kept(level: level, lower: snapshot.setting, upper: snapshot.setting)
        var raster: MoireFootprintRaster = MoireFootprintRaster(view: view, boxes: boxes)
        var found: [Shape] = []
        for part in snapshot.parts {
            let state: MoirePartState = MoirePartState(part: part, snapshot: snapshot, level: level)
            let mesh: Mesh = part.mesh
            let runs: [VertexCodeRun]? = MoirePartCodes.runs(part, snapshot: snapshot, level: level, kept: kept)
            let total: Int = mesh.positions.count
            if let runs {
                // The codes are read from the runs, which spares the coded copy of the mesh; the check is that copy's.
                var sum: Int = 0
                for run in runs { sum += run.count }
                guard sum == total else { throw MoireLookError.codes(part: "\(part.kind.rawValue) \(part.index)") }
            }
            var runOf: [Int] = [Int](repeating: 0, count: total)
            var drawn: [Bool] = []
            var points: [Vec3] = mesh.positions
            var start: Int = 0
            let first: Int = found.count
            for (number, run) in (runs ?? [VertexCodeRun(count: total, code: 0)]).enumerated() {
                let code: Int = run.code
                let surface: MoireSurface = MoireShading.surface(code: code, state: state)
                found.append(Shape(state: state, code: code, number: number, surface: surface))
                let range: Range<Int> = start..<(start + run.count)
                let isBlended: Bool = surface == .bar || surface == .ball
                // No rule moves a vertex by more than the largest cap, so a shape far from every box is left out.
                let isNear: Bool = !isBlended && Self.isDrawn(state, code: code)
                    && raster.reaches(mesh.positions, range, margin: look.capLimit)
                drawn.append(isNear)
                for vertex in range { runOf[vertex] = number }
                if isNear {
                    for vertex in range {
                        points[vertex] = MoireShading.moved(points[vertex], code: code, state: state, view: view,
                                                            look: look)
                    }
                    raster.project(points, range)
                }
                start += run.count
            }
            var corner: Int = 0
            while corner + 2 < mesh.indices.count {
                let a: Int = Int(mesh.indices[corner])
                let b: Int = Int(mesh.indices[corner + 1])
                let c: Int = Int(mesh.indices[corner + 2])
                corner += 3
                let run: Int = runOf[a]
                guard runOf[b] == run, runOf[c] == run else {
                    throw MoireLookError.codes(part: "\(part.kind.rawValue) \(part.index)")
                }
                if drawn[run] { raster.fill(a, b, c, shape: first + run, points: points, normals: mesh.normals) }
            }
        }
        self.width = raster.lens.width
        self.height = raster.lens.height
        self.shapes = found
        self.samples = raster.samples
    }

    /// Whether a run is drawn at the share of its part: a coming or going star (codes 4 … 7) and a changing verdict
    /// are left out below `MoireShading.leastShare`, as the vertex stage leaves them out. At rest every share is 1.
    ///
    /// Range: any state and code. Cost: O(1). Deterministic.
    static func isDrawn(_ state: MoirePartState, code: Int) -> Bool {
        let isChanging: Bool = state.kind == .verdict || (state.kind == .stars && code >= 4)
        return !isChanging || state.share >= MoireShading.leastShare
    }

    /// The pixels whose front shape has one of `surfaces`.
    ///
    /// Range: a square view only (precondition of ``ProjectedCoverage``). Cost: O(pixels). Deterministic.
    func mask(_ surfaces: Set<MoireSurface>) -> ProjectedCoverage {
        precondition(width == height, "a mask needs a square view")
        var accepted: [Bool] = []
        accepted.reserveCapacity(shapes.count)
        for shape in shapes { accepted.append(surfaces.contains(shape.surface)) }
        var cells: [Bool] = [Bool](repeating: false, count: samples.count)
        for (pixel, sample) in samples.enumerated() where sample.shape >= 0 {
            cells[pixel] = accepted[sample.shape]
        }
        return ProjectedCoverage(size: width, cells: cells)
    }
}

/// A view as the footprint projects it: world positions to pixels from the top left.
///
/// Range: any view; a size below 1 counts as 1. Cost: O(1) per point. Deterministic.
struct MoireFootprintLens {
    /// A position on the screen.
    struct Point {
        /// Pixels from the left edge.
        var x: Double
        /// Pixels from the top edge.
        var y: Double
        /// 1 ÷ clip w; 0 for a position behind the eye.
        var near: Double
    }

    /// The width of the view in pixels.
    let width: Int
    /// The height of the view in pixels.
    let height: Int
    /// The view-projection matrix.
    let matrix: Mat4

    /// The lens of `view`. Cost: O(1). Deterministic.
    init(view: MoireView) {
        width = max(1, view.width)
        height = max(1, view.height)
        matrix = view.camera.viewProjection(aspect: Double(width) / Double(height))
    }

    /// `position` on the screen. Range: any position. Cost: O(1). Deterministic.
    func point(_ position: Vec3) -> Point {
        let m: Mat4 = matrix
        let x: Double = m.c0.x * position.x + m.c1.x * position.y + m.c2.x * position.z + m.c3.x
        let y: Double = m.c0.y * position.x + m.c1.y * position.y + m.c2.y * position.z + m.c3.y
        let w: Double = m.c0.w * position.x + m.c1.w * position.y + m.c2.w * position.z + m.c3.w
        guard w > 1e-9 else { return Point(x: 0, y: 0, near: 0) }
        return Point(x: (x / w * 0.5 + 0.5) * Double(width), y: (0.5 - y / w * 0.5) * Double(height), near: 1 / w)
    }

    /// The least pixel box around the box `low` … `high`, `margin` wider in x and y; nil when a corner lies behind the
    /// eye. Range: any box. Cost: eight points. Deterministic.
    func bounds(_ low: Vec3, _ high: Vec3, margin: Double) -> (low: Vec2, high: Vec2)? {
        var least: Vec2 = Vec2(Double.infinity, Double.infinity)
        var most: Vec2 = Vec2(-Double.infinity, -Double.infinity)
        for corner in 0..<8 {
            let x: Double = corner & 1 == 0 ? low.x - margin : high.x + margin
            let y: Double = corner & 2 == 0 ? low.y - margin : high.y + margin
            let seen: Point = point(Vec3(x, y, corner & 4 == 0 ? low.z : high.z))
            if seen.near == 0 { return nil }
            least = Vec2(min(least.x, seen.x), min(least.y, seen.y))
            most = Vec2(max(most.x, seen.x), max(most.y, seen.y))
        }
        return (low: least, high: most)
    }
}

/// The depth-tested raster behind ``MoireFootprint``: pixel centres, faces towards the eye, perspective-correct values.
///
/// Range: any view; a triangle with a corner behind the eye is left out. Cost: O(covered pixels) per triangle.
/// Deterministic.
struct MoireFootprintRaster {
    typealias Point = MoireFootprintLens.Point

    /// The view.
    let lens: MoireFootprintLens
    /// Per row the disjoint pixel ranges that are wanted, from left to right.
    let spans: [[ClosedRange<Int>]]
    /// The boxes inside the view.
    let boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)]
    /// The picture so far.
    private(set) var samples: [MoireFootprint.Sample]
    /// Per pixel 1 ÷ w of the front point so far; 0 where nothing is.
    private var depth: [Double]
    /// The projected vertices of the part in work.
    private var screen: [Point] = []

    /// An empty picture of `view`: −1 in the boxes, −2 outside them. Cost: O(pixels + boxes · height). Deterministic.
    init(view: MoireView, boxes: [(x: ClosedRange<Int>, y: ClosedRange<Int>)]?) {
        let lens: MoireFootprintLens = MoireFootprintLens(view: view)
        let w: Int = lens.width
        let h: Int = lens.height
        var inside: [(x: ClosedRange<Int>, y: ClosedRange<Int>)] = []
        for box in boxes ?? [(x: 0...(w - 1), y: 0...(h - 1))] {
            let left: Int = max(0, box.x.lowerBound)
            let right: Int = min(w - 1, box.x.upperBound)
            let top: Int = max(0, box.y.lowerBound)
            let bottom: Int = min(h - 1, box.y.upperBound)
            if left <= right && top <= bottom { inside.append((x: left...right, y: top...bottom)) }
        }
        inside.sort { $0.x.lowerBound < $1.x.lowerBound }
        var rows: [[ClosedRange<Int>]] = [[ClosedRange<Int>]](repeating: [], count: h)
        for box in inside {
            for y in box.y {
                if let last = rows[y].last, box.x.lowerBound <= last.upperBound + 1 {
                    rows[y][rows[y].count - 1] = last.lowerBound...max(last.upperBound, box.x.upperBound)
                } else {
                    rows[y].append(box.x)
                }
            }
        }
        let zero: Vec3 = Vec3(0, 0, 0)
        let outside: MoireFootprint.Sample = MoireFootprint.Sample(shape: -2, position: zero, normal: zero)
        let empty: MoireFootprint.Sample = MoireFootprint.Sample(shape: -1, position: zero, normal: zero)
        var picture: [MoireFootprint.Sample] = [MoireFootprint.Sample](repeating: outside, count: w * h)
        for (y, row) in rows.enumerated() {
            for span in row {
                for x in span { picture[y * w + x] = empty }
            }
        }
        self.lens = lens
        self.spans = rows
        self.boxes = inside
        self.samples = picture
        self.depth = [Double](repeating: 0, count: w * h)
    }

    /// Whether the box of `positions` in `range`, `margin` wider in x and y, may touch a wanted pixel; true when a
    /// corner lies behind the eye. Cost: O(range + boxes). Deterministic.
    func reaches(_ positions: [Vec3], _ range: Range<Int>, margin: Double) -> Bool {
        guard let start = range.first else { return false }
        var low: Vec3 = positions[start]
        var high: Vec3 = low
        for vertex in range {
            let p: Vec3 = positions[vertex]
            if p.x < low.x { low.x = p.x }
            if p.y < low.y { low.y = p.y }
            if p.z < low.z { low.z = p.z }
            if p.x > high.x { high.x = p.x }
            if p.y > high.y { high.y = p.y }
            if p.z > high.z { high.z = p.z }
        }
        guard let seen = lens.bounds(low, high, margin: margin) else { return true }
        for box in boxes where seen.low.x <= Double(box.x.upperBound + 1) && seen.high.x >= Double(box.x.lowerBound)
            && seen.low.y <= Double(box.y.upperBound + 1) && seen.high.y >= Double(box.y.lowerBound) {
            return true
        }
        return false
    }

    /// Projects the vertices of `range` for the triangles that follow. Range: inside `positions`. Cost: O(range).
    /// Deterministic.
    mutating func project(_ positions: [Vec3], _ range: Range<Int>) {
        if screen.count < positions.count {
            let behind: Point = Point(x: 0, y: 0, near: 0)
            screen += [Point](repeating: behind, count: positions.count - screen.count)
        }
        for vertex in range { screen[vertex] = lens.point(positions[vertex]) }
    }

    /// Draws one triangle of projected vertices into the wanted pixels: where it faces the eye and is nearest.
    ///
    /// Range: vertices given to ``project(_:_:)`` before. Cost: O(wanted pixels of its box). Deterministic: of two
    /// surfaces at one depth the first stays.
    mutating func fill(_ ia: Int, _ ib: Int, _ ic: Int, shape: Int, points: [Vec3], normals: [Vec3]) {
        let a: Point = screen[ia]
        let b: Point = screen[ib]
        let c: Point = screen[ic]
        guard a.near > 0, b.near > 0, c.near > 0 else { return }
        // Rows run down, so a face that turns towards the eye has a negative area here.
        let area: Double = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        guard area < -1e-12 else { return }
        let top: Double = max(0, min(a.y, min(b.y, c.y)).rounded(.down))
        let bottom: Double = min(Double(lens.height - 1), max(a.y, max(b.y, c.y)).rounded(.up))
        let left: Double = max(0, min(a.x, min(b.x, c.x)).rounded(.down))
        let right: Double = min(Double(lens.width - 1), max(a.x, max(b.x, c.x)).rounded(.up))
        guard top <= bottom, left <= right else { return }
        let ux: Double = (b.y - c.y) / area
        let vx: Double = (c.y - a.y) / area
        for y in Int(top)...Int(bottom) {
            let py: Double = Double(y) + 0.5
            for span in spans[y] {
                let from: Int = max(span.lowerBound, Int(left))
                let to: Int = min(span.upperBound, Int(right))
                guard from <= to else { continue }
                let u0: Double = (b.x * (c.y - py) - (b.y - py) * c.x) / area
                let v0: Double = (c.x * (a.y - py) - (c.y - py) * a.x) / area
                for x in from...to {
                    let px: Double = Double(x) + 0.5
                    let u: Double = u0 + ux * px
                    let v: Double = v0 + vx * px
                    let s: Double = 1 - u - v
                    guard u >= 0, v >= 0, s >= 0 else { continue }
                    let ku: Double = u * a.near
                    let kv: Double = v * b.near
                    let ks: Double = s * c.near
                    let near: Double = ku + kv + ks
                    let pixel: Int = y * lens.width + x
                    guard near > depth[pixel] else { continue }
                    depth[pixel] = near
                    let position: Vec3 = (points[ia] * ku + points[ib] * kv + points[ic] * ks) / near
                    let normal: Vec3 = (normals[ia] * ku + normals[ib] * kv + normals[ic] * ks) / near
                    samples[pixel] = MoireFootprint.Sample(shape: shape, position: position, normal: normal)
                }
            }
        }
    }
}
#endif
