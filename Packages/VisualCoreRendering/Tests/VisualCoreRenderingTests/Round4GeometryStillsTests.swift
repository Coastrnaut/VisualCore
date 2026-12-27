// Round4GeometryStillsTests — feature R04-F04 T-R04F04-024 (FR-R04F04-012; SC-R04F04-008; US5; plan §Stills). Five
// 64 × 64 stills of the feature's geometry from the real renderer, off screen through `RenderHost.renderOffscreen` with
// `PartMeshDrawing`: a cube placed by `Mesh.aligned`, the cut facet's edges of a wedge, a tick ribbon, a lofted
// frustum, and a crystal joint (a chamfered octahedron with a capsule on the edge it would share with its neighbour).
//   - Camera: `OrbitCamera` at the centre of the parts' common bounding box, 3.0 × its radius (half its diagonal) away,
//     yaw −0.6, pitch 0.35, vertical field of view 60°. Black background, one opaque colour per part with one channel
//     at 1.
//   - Checks: more than 0 and fewer than all pixels lit (a channel above 10); the lit pixels' centre within 4 pixels of
//     the projected bounds centre; against the CPU mask at least 95 % drawn and at most 2 % stray. The renderer culls
//     back faces and the tubes, the ribbon and the frustum are open, so the mask holds front-facing triangles only.
//   - Output: `PROBE still <id> covered <n> offset <px> drawn <r> stray <r> sha256=<hex>` (the SHA-256 of the PNG); the
//     PNG goes to `VC_WRITE_STILLS`/<id>.png when that names a folder. No golden pixels: GPU rounding differs.
// Every host is destroyed with no GPU part left and no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreTestSupport
@testable import VisualCoreRendering

/// One keyed part of a still: its mesh and its opaque colour.
private struct StillPart {
    let key: String
    let mesh: Mesh
    let color: Vec4
}

/// Draws the parts of one still through one fixed camera; a thrown draw is recorded and releases everything.
@MainActor
private final class GeometryStillScene: RenderScene {
    let drawing: PartMeshDrawing<String> = PartMeshDrawing<String>()
    let camera: OrbitCamera
    let colors: [String: Vec4]
    /// The description of the last thrown draw, or nil.
    var failure: String?

    init(parts: [StillPart], camera: OrbitCamera) {
        self.camera = camera
        var colors: [String: Vec4] = [:]
        var meshes: [(key: String, mesh: Mesh)] = []
        for part in parts {
            colors[part.key] = part.color
            meshes.append((key: part.key, mesh: part.mesh))
        }
        self.colors = colors
        drawing.clearColor = Vec4(0, 0, 0, 1)
        drawing.update(meshes)
    }

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let aspect: Double = Double(context.pixelWidth) / Double(max(context.pixelHeight, 1))
        let table: [String: Vec4] = colors
        do {
            try drawing.draw(colors: { (key: String) -> Vec4 in table[key] ?? Vec4(1, 1, 1, 1) }, view: camera.view(),
                             projection: camera.projection(aspect: aspect), fog: nil, context: context)
        } catch {
            failure = "\(error)"
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) {
        drawing.release()
    }
}

@Suite("Round4GeometryStillsTests", .serialized) @MainActor
struct Round4GeometryStillsTests {
    /// The still edge in pixels.
    static let size: Int = 64
    /// A pixel is lit when a channel is above this value; a face in full shade is about 38.
    static let litThreshold: UInt8 = 10
    /// The largest distance in pixels between the lit pixels' centre and the projected bounds centre.
    static let centreLimit: Double = 4
    /// The least share of mask pixels with a lit pixel within 1.
    static let drawnLimit: Double = 0.95
    /// The largest share of lit pixels away from the mask.
    static let strayLimit: Double = 0.02

    // MARK: - Fixtures

    /// The box [0, 4]³ cut by 2x + y + z ≤ 7.
    private static func wedge() throws -> ExactPolytope {
        let box: ExactPolytope = try ExactPolytope(boxMin: (0, 0, 0), boxMax: (4, 4, 4))
        return try box.clipped(by: try HalfSpace(a: 2, b: 1, c: 1, d: 7))
    }

    /// The octahedron |x − cx| + |y − cy| + |z| ≤ 2, cut from its bounding box.
    private static func octahedron(_ cx: Int32, _ cy: Int32) throws -> ExactPolytope {
        var solid: ExactPolytope = try ExactPolytope(boxMin: (cx - 2, cy - 2, -2), boxMax: (cx + 2, cy + 2, 2))
        let signs: [Int32] = [1, -1]
        for sx in signs {
            for sy in signs {
                for sz in signs {
                    let offset: Int64 = Int64(2 + sx * cx + sy * cy)
                    solid = try solid.clipped(by: try HalfSpace(a: sx, b: sy, c: sz, d: offset))
                }
            }
        }
        return solid
    }

    // MARK: - Drawing and checks

    /// The centre and radius (half the diagonal) of the axis-aligned box around all `meshes`.
    private static func bounds(of meshes: [Mesh]) throws -> (centre: Vec3, radius: Double) {
        let box: MeshBounds = try Mesh.merged(meshes).bounds
        return (centre: try #require(box.center), radius: try #require(box.radius))
    }

    /// The fixed camera of every still for the parts' bounds.
    private static func camera(centre: Vec3, radius: Double) -> OrbitCamera {
        OrbitCamera(target: centre, distance: 3.0 * radius, yaw: -0.6, pitch: 0.35, fovY: Double.pi / 3)
    }

    /// `mesh` with only the triangles that wind counter-clockwise on screen under `viewProjection` (y up), the ones
    /// the renderer does not cull. Every vertex lies in front of the still camera.
    private static func frontFacing(_ mesh: Mesh, viewProjection: Mat4) -> Mesh {
        var xs: [Double] = []
        var ys: [Double] = []
        for position in mesh.positions {
            let ndc: Vec3 = viewProjection.applyPoint(position)
            xs.append(ndc.x)
            ys.append(ndc.y)
        }
        var front: Mesh = mesh
        front.indices = []
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: Int = Int(mesh.indices[t])
            let b: Int = Int(mesh.indices[t + 1])
            let c: Int = Int(mesh.indices[t + 2])
            let left: Double = (xs[b] - xs[a]) * (ys[c] - ys[a])
            let right: Double = (ys[b] - ys[a]) * (xs[c] - xs[a])
            if left - right > 0 { front.indices += [mesh.indices[t], mesh.indices[t + 1], mesh.indices[t + 2]] }
            t += 3
        }
        return front
    }

    /// Draws `parts`, runs every check of the file header and writes the PNG when a folder is named.
    private func still(_ id: String, _ parts: [StillPart]) throws {
        let size: Int = Self.size
        var meshes: [Mesh] = []
        for part in parts { meshes.append(part.mesh) }
        let bounds: (centre: Vec3, radius: Double) = try Self.bounds(of: meshes)
        let camera: OrbitCamera = Self.camera(centre: bounds.centre, radius: bounds.radius)
        let scene: GeometryStillScene = GeometryStillScene(parts: parts, camera: camera)
        let host: RenderHost = try RenderHost(scene: scene)
        defer {
            host.destroy()
            #expect(scene.drawing.gpuParts == 0, "\(id): teardown released the parts")
            #expect(host.resources.stats.leaked == 0, "\(id): leaked GPU objects")
        }
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(scene.failure == nil, "\(id): \(scene.failure ?? "")")
        #expect(scene.drawing.gpuParts == parts.count, "\(id)")
        try #require(image.width == size && image.height == size, "\(id)")

        var lit: [Bool] = [Bool](repeating: false, count: size * size)
        var covered: Int = 0
        var sumX: Double = 0
        var sumY: Double = 0
        for y in 0..<size {
            for x in 0..<size {
                let pixel: SIMD4<UInt8> = image.pixel(x: x, y: y)
                let brightest: UInt8 = max(pixel.x, max(pixel.y, pixel.z))
                guard brightest > Self.litThreshold else { continue }
                lit[y * size + x] = true
                covered += 1
                sumX += Double(x) + 0.5
                sumY += Double(y) + 0.5
            }
        }
        #expect(covered > 0, "\(id): nothing is lit")
        #expect(covered < size * size, "\(id): every pixel is lit")

        let edge: Double = Double(size)
        let centre: Vec3 = camera.project(bounds.centre, aspect: 1)
        let centreX: Double = (centre.x * 0.5 + 0.5) * edge
        let centreY: Double = (0.5 - centre.y * 0.5) * edge
        let count: Double = Double(max(covered, 1))
        let dx: Double = sumX / count - centreX
        let dy: Double = sumY / count - centreY
        let offset: Double = (dx * dx + dy * dy).squareRoot()
        #expect(offset <= Self.centreLimit, "\(id): the lit pixels' centre is \(offset) pixels off")

        let matrix: Mat4 = camera.viewProjection(aspect: 1)
        var front: [Mesh] = []
        for mesh in meshes { front.append(Self.frontFacing(mesh, viewProjection: matrix)) }
        let mask: ProjectedCoverage = ProjectedCoverage.mask(front, viewProjection: matrix, size: size)
        #expect(mask.count > 0, "\(id): the CPU mask is empty")
        let ratios: (drawn: Double, stray: Double) = mask.ratios(lit: lit)
        #expect(ratios.drawn >= Self.drawnLimit, "\(id): drawn \(ratios.drawn)")
        #expect(ratios.stray <= Self.strayLimit, "\(id): stray \(ratios.stray)")

        let png: Data = try StillImageEncoder.pngData(image)
        let hash: String = StableHash.sha256Hex([UInt8](png))
        print("PROBE still \(id) covered \(covered) offset \(offset) drawn \(ratios.drawn) stray \(ratios.stray) "
              + "sha256=\(hash)")
        if let folder = RegressionFixtures.stillsFolder {
            try StillImageEncoder.writePNG(image, name: "\(id).png", folder: folder)
        }
    }

    // MARK: - Stills

    @Test func framedCube() throws {
        let cube: Mesh = try Mesh.cube().aligned(along: Vec3(1, 2, 2), at: Vec3(1, 2, 3))
        try still("framed-cube", [StillPart(key: "cube", mesh: cube, color: Vec4(1, 0.55, 0.2, 1))])
    }

    @Test func wedgeEdges() throws {
        let facet: [PolytopeEdge] = [PolytopeEdge(2, 4), PolytopeEdge(2, 5), PolytopeEdge(4, 6), PolytopeEdge(5, 7),
                                     PolytopeEdge(6, 7)]
        let tubes: Mesh = try PolytopeMeshes.edgeTubes(try Self.wedge(), edges: facet, radius: 0.12, sides: 8)
        try still("wedge-edges", [StillPart(key: "tubes", mesh: tubes, color: Vec4(0.3, 1, 0.6, 1))])
    }

    @Test func tickRibbon() throws {
        let trail: [Vec3] = [
            Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(1, 0, 0), Vec3(1, 0, 0), Vec3(2, 1, 0), Vec3(3, 1, 0), Vec3(3, 1, 0),
            Vec3(4, 2, 1),
        ]
        let ribbon: Mesh = try Mesh.tickRibbon(trail, width: .constant(0.5), initialNormal: Vec3(0, 0, 1))
        try still("tick-ribbon", [StillPart(key: "ribbon", mesh: ribbon, color: Vec4(0.3, 0.7, 1, 1))])
    }

    @Test func frustumLoft() throws {
        let lower: [Vec3] = [Vec3(-1, 0, -1), Vec3(-1, 0, 1), Vec3(1, 0, 1), Vec3(1, 0, -1)]
        let upper: [Vec3] = [Vec3(-0.5, 2, -0.5), Vec3(-0.5, 2, 0.5), Vec3(0.5, 2, 0.5), Vec3(0.5, 2, -0.5)]
        let wall: Mesh = try Mesh.loft(lower: lower, upper: upper, closed: true)
        try still("frustum-loft", [StillPart(key: "wall", mesh: wall, color: Vec4(1, 0.9, 0.4, 1))])
    }

    @Test func crystalJoint() throws {
        let solid: ExactPolytope = try Self.octahedron(0, 0)
        let contact: PolytopeContact = PolytopeContact(solid, try Self.octahedron(2, 2))
        let ends: [Vec3] = PolytopeMeshes.points(contact.region)
        try #require(ends == [Vec3(0, 2, 0), Vec3(2, 0, 0)], "the shared edge")
        let crystal: Mesh = PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(solid, depth: 1))
        let glow: Mesh = try Mesh.capsule(from: ends[0], to: ends[1], radius: 0.15, segments: 6)
        try still("crystal-joint", [StillPart(key: "crystal", mesh: crystal, color: Vec4(0.45, 0.4, 1, 1)),
                                    StillPart(key: "glow", mesh: glow, color: Vec4(1, 0.8, 0.3, 1))])
    }
}
#endif
