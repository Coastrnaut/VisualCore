// FamilyBatchFrameTests — feature R03-F06 T-R03F06-007 (US4; FR-R03F06-009, SC-R03F06-007; clarification 5; research
// D7). The representative scene of each Round 3 family (procedural meshes only) is planned by `BatchPlanner.plan`
// against its tier-3 `FamilyBudget` and drawn draw by draw through `InstancedMeshRenderer` into a 128 × 128 RGBA8
// target with depth on the simulator (OpenGL ES → ANGLE → Metal). Per frame: at least 5% of the pixels differ from the
// clear colour; the centre pixel, where a near opaque object covers a far object of another colour, shows the near
// colour within ±8 per channel; every GPU object is released (live count back to its start, 0 leaked at destroy); one
// `PROBE <family> <runtime> 128x128 sha256=<hex>` line is printed and the frame is attached. Fixed camera, no time
// input. Every renderer uses a head light (light direction +z, the camera's view axis), so a surface facing the camera
// shows exactly its base colour; each scene's near object is placed so its camera-facing vertex or face lies on the ray
// through the centre pixel. Errors inside the GL closure are captured because `RenderHost` reports scene errors itself.
import CVisualCoreGL
import CryptoKit
import Foundation
import UIKit
import VisualCoreMath
import VisualCoreScenes
import XCTest
@testable import VisualCoreRendering

/// One family's representative scene: the draw items, one fixed colour per item and the expected centre colour.
struct FamilyFrameScene {
    /// The family whose budget the scene is planned against.
    let family: RenderFamily
    /// The draw items in planner order (opaque and translucent mixed as the scene declares them).
    let items: [DrawItem]
    /// One straight (not premultiplied) RGBA colour per item; the shader multiplies rgb by alpha.
    let colours: [Vec4]
    /// The colour of the near opaque object that covers the centre pixel.
    let nearColour: Vec4
    /// Mesh vertices × instances summed over the items.
    var vertexCount: Int {
        var total: Int = 0
        for item in items { total += item.mesh.positions.count * item.models.count }
        return total
    }
    /// Instances summed over the items.
    var instanceCount: Int {
        var total: Int = 0
        for item in items { total += item.models.count }
        return total
    }
}

@MainActor
final class FamilyBatchFrameTests: XCTestCase {

    // MARK: Camera and frame constants

    /// Target edge in pixels (square).
    static let size: Int = 128
    /// The camera position: on the +z axis, looking at the origin.
    static let eye: Vec3 = Vec3(0, 0, 6)
    /// Vertical field of view in radians (45°).
    static let fovY: Double = Double.pi / 4
    /// The fixed view matrix.
    static let view: Mat4 = Mat4.lookAt(eye: eye, target: Vec3(0, 0, 0), up: Vec3(0, 1, 0))
    /// The fixed projection matrix (aspect 1).
    static let projection: Mat4 = Mat4.perspective(fovY: fovY, aspect: 1, near: 0.1, far: 20)
    /// The clear colour (RGBA 0…1).
    static let clear: Vec4 = Vec4(0.05, 0.05, 0.1, 1)
    /// The checked pixel: column and row (rows bottom-up, as `RenderTarget.readPixels` returns them).
    static let centre: Int = 64
    /// The largest per-channel difference allowed between the centre pixel and the near colour.
    static let tolerance: Int = 8

    /// The point at world depth `z` on the ray through the centre of pixel (64, 64): NDC x = y = 64.5 / 64 − 1.
    static func centreRay(z: Double) -> Vec3 {
        let ndc: Double = (Double(centre) + 0.5) / (Double(size) / 2) - 1
        let distance: Double = eye.z - z
        let offset: Double = ndc * distance * tan(fovY / 2)
        return Vec3(offset, offset, z)
    }

    /// A colour channel 0…1 as the byte the RGBA8 target stores.
    static func byte(_ value: Double) -> Int {
        Int((min(max(value, 0), 1) * 255).rounded())
    }

    /// A family name as a log key: lower case, spaces as hyphens ("wave-mathematics").
    static func familyKey(_ family: RenderFamily) -> String {
        family.rawValue.lowercased().replacingOccurrences(of: " ", with: "-")
    }

    /// Lower-case hex SHA-256 of `bytes`.
    static func sha256(_ bytes: [UInt8]) -> String {
        SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
    }

    /// The model matrix translation · rotation · scale (the mesh is scaled first, then rotated, then moved).
    static func model(at position: Vec3, rotation: Quat? = nil, scale: Vec3) -> Mat4 {
        var matrix: Mat4 = Mat4.translation(position)
        if let rotation { matrix = matrix * Mat4.rotation(rotation) }
        return matrix * Mat4.scale(scale)
    }

    // MARK: Scenes (clarification 5)

    /// Wave mathematics: 4 harmonic tubes (z −1, far) and 256 instanced marker spheres in a 16 × 16 grid (z 0.5).
    /// Near over far: the grid's marker (8, 8) is centred so its camera-facing equator vertex (normal +z) lies on the
    /// centre ray; behind it, wave 2 (y = 0.25 sin 1.6x, through the origin) crosses the image centre.
    static func waveScene() throws -> FamilyFrameScene {
        var items: [DrawItem] = []
        var colours: [Vec4] = []
        let markerRadius: Double = 0.12
        let gridZ: Double = 0.5
        let anchor: Vec3 = centreRay(z: gridZ + markerRadius)
        var markers: [Mat4] = []
        for row in 0..<16 {
            for column in 0..<16 {
                let position: Vec3 = Vec3(anchor.x + Double(column - 8) * 0.3, anchor.y + Double(row - 8) * 0.3, gridZ)
                markers.append(model(at: position, scale: Vec3(markerRadius, markerRadius, markerRadius)))
            }
        }
        // 13 × 9 = 117 vertices; rings 8 puts a ring on the equator, so the vertex at φ = 0 has normal (0, 0, 1).
        let sphere: Mesh = Mesh.uvSphere(segments: 12, rings: 8, radius: 1)
        items.append(DrawItem(mesh: sphere, models: markers, translucent: false))
        colours.append(Vec4(0.95, 0.85, 0.2, 1))
        let bases: [Double] = [-1.2, -0.6, 0, 0.75]
        let phases: [Double] = [0.9, 2.1, 0, 4.0]
        let waveColours: [Vec4] = [Vec4(0.2, 0.45, 0.95, 1), Vec4(0.25, 0.8, 0.55, 1),
                                   Vec4(0.75, 0.3, 0.9, 1), Vec4(0.95, 0.4, 0.3, 1)]
        for wave in 0..<4 {
            var positions: [Vec3] = []
            for index in 0..<48 {
                let x: Double = -2.8 + 5.6 * Double(index) / 47
                positions.append(Vec3(x, bases[wave] + 0.25 * sin(1.6 * x + phases[wave]), -1))
            }
            let samples: CurveSamples = try CurveSamples(positions: positions, closed: false)
            // 48 rings × 9 = 432 vertices, no caps.
            let tube: Mesh = try Mesh.tube(samples: samples, radius: 0.07, sides: 8, caps: false)
            items.append(DrawItem(mesh: tube, models: [Mat4.identity], translucent: false))
            colours.append(waveColours[wave])
        }
        return FamilyFrameScene(family: .waveMathematics, items: items, colours: colours, nearColour: colours[0])
    }

    /// Chromatic logic: 16 translucent glass cubes (z −1.4 … −2.3, sorted far to near by the planner) in two
    /// checkerboard items, and 12 opaque edge tubes framing a cube of edge 1.2 (z −0.2 … 1.0).
    /// Near over far: the frame's front-left vertical edge (z 1.0) is placed so its camera-facing ring vertex
    /// (normal +z) lies on the centre ray; behind it, the glass cube at grid (0, 0) covers the image centre.
    static func chromaticScene() throws -> FamilyFrameScene {
        var glassA: [Mat4] = []
        var glassB: [Mat4] = []
        let coordinates: [Double] = [-1.6, -0.8, 0, 0.8]
        for row in 0..<4 {
            for column in 0..<4 {
                let index: Int = row * 4 + column
                let position: Vec3 = Vec3(coordinates[column], coordinates[row], -1.4 - 0.06 * Double(index))
                let matrix: Mat4 = model(at: position, scale: Vec3(0.7, 0.7, 0.7))
                if (row + column) % 2 == 0 { glassA.append(matrix) } else { glassB.append(matrix) }
            }
        }
        let radius: Double = 0.08
        let half: Double = 0.6
        let frontZ: Double = 1.0
        let x0: Double = centreRay(z: frontZ + radius).x
        let length: Vec3 = Vec3(1, 2 * half, 1)
        var edges: [Mat4] = []
        let alongX: Quat = Quat(axis: Vec3(0, 0, 1), angle: Double.pi / 2)
        let alongZ: Quat = Quat(axis: Vec3(1, 0, 0), angle: Double.pi / 2)
        for xi in 0..<2 {
            for zi in 0..<2 {
                let position: Vec3 = Vec3(x0 + 2 * half * Double(xi), 0, frontZ - 2 * half * Double(zi))
                edges.append(model(at: position, scale: length))   // vertical: no rotation keeps the +z normal exact
            }
        }
        for yi in 0..<2 {
            for zi in 0..<2 {
                let position: Vec3 = Vec3(x0 + half, -half + 2 * half * Double(yi), frontZ - 2 * half * Double(zi))
                edges.append(model(at: position, rotation: alongX, scale: length))
            }
        }
        for xi in 0..<2 {
            for yi in 0..<2 {
                let position: Vec3 = Vec3(x0 + 2 * half * Double(xi), -half + 2 * half * Double(yi), frontZ - half)
                edges.append(model(at: position, rotation: alongZ, scale: length))
            }
        }
        // A unit segment along y: its first frame normal is +x, so with 8 sides one ring vertex faces +z.
        let segment: CurveSamples = try CurveSamples(positions: [Vec3(0, -0.5, 0), Vec3(0, 0.5, 0)], closed: false)
        // 2 rings × 9 + 2 caps × 9 = 36 vertices.
        let edgeTube: Mesh = try Mesh.tube(samples: segment, radius: radius, sides: 8, caps: true)
        let cube: Mesh = Mesh.cube()   // 24 vertices
        let items: [DrawItem] = [
            DrawItem(mesh: cube, models: glassA, translucent: true),
            DrawItem(mesh: edgeTube, models: edges, translucent: false),
            DrawItem(mesh: cube, models: glassB, translucent: true),
        ]
        let colours: [Vec4] = [Vec4(0.2, 0.75, 0.95, 0.45), Vec4(0.95, 0.75, 0.2, 1), Vec4(0.95, 0.25, 0.7, 0.45)]
        return FamilyFrameScene(family: .chromaticLogic, items: items, colours: colours, nearColour: colours[1])
    }

    /// Temporal puzzles: one solid cube (the present, z 1.0) and 8 translucent ghost copies at past times
    /// t = 1 … 8 on p(t) = (0.5 sin 0.9t, 0.4 sin 1.3t, 1 − 0.45t), each turned 0.25t about y.
    /// Near over far: the solid's front face (z 1.5, normal +z) covers the image centre; behind it the ghost at t = 7,
    /// centred near (0.01, 0.13, −2.15) with half size 0.5, covers the centre too.
    static func temporalScene() -> FamilyFrameScene {
        let cube: Mesh = Mesh.cube()   // 24 vertices
        var ghosts: [Mat4] = []
        for step in 1...8 {
            let t: Double = Double(step)
            let position: Vec3 = Vec3(0.5 * sin(0.9 * t), 0.4 * sin(1.3 * t), 1 - 0.45 * t)
            let turn: Quat = Quat(axis: Vec3(0, 1, 0), angle: 0.25 * t)
            ghosts.append(model(at: position, rotation: turn, scale: Vec3(1, 1, 1)))
        }
        let solid: Mat4 = model(at: Vec3(0, 0, 1), scale: Vec3(1, 1, 1))
        let items: [DrawItem] = [
            DrawItem(mesh: cube, models: [solid], translucent: false),
            DrawItem(mesh: cube, models: ghosts, translucent: true),
        ]
        let colours: [Vec4] = [Vec4(0.9, 0.55, 0.15, 1), Vec4(0.3, 0.6, 0.95, 0.35)]
        return FamilyFrameScene(family: .temporalPuzzles, items: items, colours: colours, nearColour: colours[0])
    }

    /// Crystal solids: a 4 × 4 × 4 lattice (64 instances) of the box [−4, 4]³ chamfered at depth 1, scaled 0.075
    /// (half size 0.3), at x, y ∈ {−0.8, 0, 0.8, 1.6} and z ∈ {0.8, 0, −0.8, −1.6}; the front layer (16) and the
    /// three back layers (48) are two items of the same mesh with different colours.
    /// Near over far: the front crystal at (0, 0, 0.8) shows its +z face (z 1.1, flat normal +z) at the image centre;
    /// the back-layer crystal at (0, 0, 0) lies directly behind it.
    static func crystalScene() throws -> FamilyFrameScene {
        let box: ExactPolytope = try ExactPolytope(boxMin: (-4, -4, -4), boxMax: (4, 4, 4))
        let chamfered: ExactPolytope = try PolytopeMeshes.chamfered(box, depth: 1)
        let crystal: Mesh = PolytopeMeshes.mesh(chamfered)   // 18 faces, 48 edges: 96 vertices
        let coordinates: [Double] = [-0.8, 0, 0.8, 1.6]
        let depths: [Double] = [0.8, 0, -0.8, -1.6]
        var front: [Mat4] = []
        var back: [Mat4] = []
        for (layer, z) in depths.enumerated() {
            for y in coordinates {
                for x in coordinates {
                    let matrix: Mat4 = model(at: Vec3(x, y, z), scale: Vec3(0.075, 0.075, 0.075))
                    if layer == 0 { front.append(matrix) } else { back.append(matrix) }
                }
            }
        }
        let items: [DrawItem] = [
            DrawItem(mesh: crystal, models: front, translucent: false),
            DrawItem(mesh: crystal, models: back, translucent: false),
        ]
        let colours: [Vec4] = [Vec4(0.55, 0.9, 0.85, 1), Vec4(0.6, 0.3, 0.85, 1)]
        return FamilyFrameScene(family: .crystalSolids, items: items, colours: colours, nearColour: colours[0])
    }

    // MARK: Drawing

    /// The outcome of one frame: the read-back pixels, the live GPU object counts before and after, any error.
    struct FrameResult {
        var pixels: [UInt8] = []
        var liveBefore: Int = -1
        var liveAfter: Int = -2
        var glError: GLenum = GLenum(GL_NO_ERROR)
        var error: String?
    }

    /// Plans `scene` at tier 3 and draws it draw by draw on a fresh host; returns the frame and the leak counts.
    func drawFrame(_ scene: FamilyFrameScene) throws -> (result: FrameResult, plan: BatchPlan, leaked: Int) {
        let budget: FamilyBudget = try FamilyBudget.round3(scene.family, tier: 3)
        let plan: BatchPlan = try BatchPlanner.plan(scene.items, view: Self.view, budget: budget)
        var result: FrameResult = FrameResult()
        let size: Int = Self.size
        let clear: Vec4 = Self.clear
        let host: RenderHost = try RenderHost(scene: ProbeScene(setup: { ctx in
            let resources: ResourceRegistry = ctx.resources
            result.liveBefore = resources.stats.liveTotal
            var renderers: [InstancedMeshRenderer] = []
            var target: RenderTarget?
            do {
                let made: RenderTarget = try resources.makeRenderTarget(width: size, height: size, format: .rgba8,
                                                                        depth: true, label: "family batch frame")
                target = made
                made.bind()
                vcglViewport(0, 0, GLsizei(size), GLsizei(size))
                vcglDisable(GLenum(GL_BLEND))
                vcglDepthMask(GLboolean(GL_TRUE))
                vcglClearColor(GLfloat(clear.x), GLfloat(clear.y), GLfloat(clear.z), GLfloat(clear.w))
                vcglClearDepthf(1)
                vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
                vcglEnable(GLenum(GL_DEPTH_TEST))
                vcglDepthFunc(GLenum(GL_LESS))
                for draw in plan.draws {
                    let item: DrawItem = scene.items[draw.item]
                    var renderer: InstancedMeshRenderer?
                    for candidate in renderers where candidate.mesh == item.mesh {
                        renderer = candidate
                        break
                    }
                    if renderer == nil {
                        let created: InstancedMeshRenderer = try InstancedMeshRenderer(mesh: item.mesh,
                                                                                      registry: resources)
                        created.lightDirection = Vec3(0, 0, 1)   // head light: a camera-facing surface is unshaded
                        renderers.append(created)
                        renderer = created
                    }
                    var instances: [MeshInstance] = []
                    for index in draw.instances {
                        instances.append(MeshInstance(model: item.models[index], color: scene.colours[draw.item]))
                    }
                    try renderer?.draw(instances, view: Self.view, projection: Self.projection, fog: nil,
                                       translucent: item.translucent)
                }
                vcglDisable(GLenum(GL_DEPTH_TEST))
                result.glError = vcglGetError()
                result.pixels = made.readPixels()
            } catch {
                result.error = "\(error)"
            }
            // Released only after every draw: renderers of equal shader source share one cached program.
            for renderer in renderers { renderer.release() }
            if let target { resources.release(target) }
            result.liveAfter = resources.stats.liveTotal
        }))
        host.view.frame = CGRect(x: 0, y: 0, width: 8, height: 8)
        host.view.layoutIfNeeded()
        host.destroy()
        return (result, plan, host.resources.stats.leaked)
    }

    /// Draws one family's scene and checks budget fit, coverage, the near-over-far pixel and leaks; prints the PROBE
    /// line and attaches the frame.
    func checkFamily(_ scene: FamilyFrameScene) throws {
        let key: String = Self.familyKey(scene.family)
        let budget: FamilyBudget = try FamilyBudget.round3(scene.family, tier: 3)
        XCTAssertLessThanOrEqual(scene.instanceCount, budget.maxInstances, "\(key) instances within tier 3")
        XCTAssertLessThanOrEqual(scene.vertexCount, budget.maxVertices, "\(key) vertices within tier 3")
        let (result, plan, leaked) = try drawFrame(scene)
        XCTAssertEqual(plan.instanceCount, scene.instanceCount, "\(key) plan covers every instance")
        XCTAssertEqual(plan.vertexCount, scene.vertexCount, "\(key) plan vertices = mesh vertices × instances")
        XCTAssertEqual(plan.drawCalls, plan.draws.count, "\(key) draw calls")
        XCTAssertLessThanOrEqual(plan.drawCalls, budget.maxDrawCalls, "\(key) draw calls within tier 3")
        var seen: [[Bool]] = []
        for item in scene.items { seen.append([Bool](repeating: false, count: item.models.count)) }
        var repeated: Int = 0
        for draw in plan.draws {
            for index in draw.instances {
                if seen[draw.item][index] { repeated += 1 }
                seen[draw.item][index] = true
            }
        }
        var missing: Int = 0
        for flags in seen {
            for flag in flags where !flag { missing += 1 }
        }
        XCTAssertEqual(repeated, 0, "\(key) no instance drawn twice")
        XCTAssertEqual(missing, 0, "\(key) no instance left out")

        XCTAssertNil(result.error, "\(key) drawing")
        XCTAssertEqual(result.glError, GLenum(GL_NO_ERROR), "\(key) GL error")
        XCTAssertEqual(result.liveAfter, result.liveBefore, "\(key) every GPU object released")
        XCTAssertEqual(leaked, 0, "\(key) 0 leaked GPU objects at destroy")
        let pixels: [UInt8] = result.pixels
        let size: Int = Self.size
        guard pixels.count == size * size * 4 else {
            XCTFail("\(key) read-back has \(pixels.count) bytes, expected \(size * size * 4)")
            return
        }
        let clearBytes: [Int] = [Self.byte(Self.clear.x), Self.byte(Self.clear.y), Self.byte(Self.clear.z)]
        var covered: Int = 0
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            for channel in 0..<3 where abs(Int(pixels[offset + channel]) - clearBytes[channel]) > 2 {
                covered += 1
                break
            }
        }
        XCTAssertGreaterThanOrEqual(covered * 20, size * size, "\(key) at least 5% covered (\(covered) px)")
        let centreOffset: Int = (Self.centre * size + Self.centre) * 4
        let expected: [Int] = [Self.byte(scene.nearColour.x), Self.byte(scene.nearColour.y),
                               Self.byte(scene.nearColour.z)]
        var actual: [Int] = []
        for channel in 0..<3 { actual.append(Int(pixels[centreOffset + channel])) }
        for channel in 0..<3 {
            XCTAssertLessThanOrEqual(abs(actual[channel] - expected[channel]), Self.tolerance,
                                     "\(key) centre pixel \(actual) shows the near colour \(expected)")
        }
        let runtime: String = UIDevice.current.systemVersion
        let hash: String = Self.sha256(pixels)
        let attachment: XCTAttachment = XCTAttachment(data: Data(pixels), uniformTypeIdentifier: "public.data")
        attachment.name = "\(key)-batch-frame"
        attachment.lifetime = .keepAlways
        add(attachment)
        print("PROBE \(key) \(runtime) \(size)x\(size) sha256=\(hash)")
        print("FamilyBatchFrameTests: \(key) \(plan.drawCalls) draws, \(plan.instanceCount) instances, "
              + "\(plan.vertexCount) vertices, \(covered) px covered, centre \(actual)")
    }

    // MARK: Tests

    func testDefaultCapEqualsTheRendererLimit() {
        XCTAssertEqual(BatchPlanner.defaultCap, InstancedMeshRenderer.maxInstances)
    }

    func testWaveMathematicsFrame() throws {
        try checkFamily(try Self.waveScene())
    }

    func testChromaticLogicFrame() throws {
        try checkFamily(try Self.chromaticScene())
    }

    func testTemporalPuzzlesFrame() throws {
        try checkFamily(Self.temporalScene())
    }

    func testCrystalSolidsFrame() throws {
        try checkFamily(try Self.crystalScene())
    }
}
