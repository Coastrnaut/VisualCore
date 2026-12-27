// LitPartTranslucentTests — R03-G17-05 lift T-R03G1705-010 (branch A; contracts/translucent.md §Tests). iOS simulator
// tests of `LitPartDrawing.translucentClasses`, off screen through `RenderHost.renderOffscreen` at 64 × 64. Flat quads
// in clip space, no camera; every class writes `vec4(encode(fit(c)) · a, a)` of the linear colour c and opacity a that
// the uniforms closure sets, so the CPU twin of a composite is the one line dst' = encode(fit(c)) · a + dst · (1 − a)
// in encoded space (semantics 4). Bounds are 2/255 per channel unless byte equality is named. Each test destroys its
// host and counts 0 leaked GPU objects. Explicit types, plain loops, no wall-clock asserts.
#if os(iOS)
import CVisualCoreGL
import Testing
import VisualCoreDiagnostics
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
@testable import VisualCoreRendering

/// The linear colour and the opacity of one program class.
private struct Surface {
    let linear: SIMD3<Double>
    let opacity: Double
}

/// The GL state the drawing promises to leave behind.
private struct LeftState: Equatable {
    var depthMask: Bool = false
    var blend: Bool = true
    var cull: Bool = true
    var depthTest: Bool = true
    var framebufferBound: Bool = false
    var viewportRestored: Bool = false

    /// Depth writes on; blend, cull and depth test off; the caller's framebuffer bound with its viewport.
    static let restored: LeftState = LeftState(depthMask: true, blend: false, cull: false, depthTest: false,
                                               framebufferBound: true, viewportRestored: true)

    /// Reads the current state against `context`.
    @MainActor static func read(_ context: RenderContext) -> LeftState {
        var state: LeftState = LeftState()
        var mask: GLboolean = GLboolean(GL_FALSE)
        vcglGetBooleanv(GLenum(GL_DEPTH_WRITEMASK), &mask)
        state.depthMask = mask == GLboolean(GL_TRUE)
        state.blend = vcglIsEnabled(GLenum(GL_BLEND)) == GLboolean(GL_TRUE)
        state.cull = vcglIsEnabled(GLenum(GL_CULL_FACE)) == GLboolean(GL_TRUE)
        state.depthTest = vcglIsEnabled(GLenum(GL_DEPTH_TEST)) == GLboolean(GL_TRUE)
        var bound: GLint = -1
        vcglGetIntegerv(GLenum(GL_FRAMEBUFFER_BINDING), &bound)
        state.framebufferBound = bound == GLint(context.framebuffer)
        var viewport: [GLint] = [-1, -1, -1, -1]
        vcglGetIntegerv(GLenum(GL_VIEWPORT), &viewport)
        state.viewportRestored = viewport == [0, 0, GLint(context.pixelWidth), GLint(context.pixelHeight)]
        return state
    }
}

/// A scene that draws one `LitPartDrawing<String>` whose classes are flat surfaces; a thrown draw is recorded with the
/// state it left and releases everything (fail closed is the caller's).
@MainActor
private final class TranslucentScene: RenderScene {
    nonisolated static let vertex: String = """
    layout(location = 0) in vec3 a_position;
    layout(location = 1) in vec3 a_normal;
    layout(location = 2) in vec2 a_uv;
    void main() {
        gl_Position = vec4(a_position, 1.0);
    }
    """
    nonisolated static let fragment: String = """
    precision highp float;
    #include "vc/fit.glsl"
    #include "vc/color.glsl"
    uniform vec4 u_surface;
    out vec4 color;
    void main() {
        color = vec4(vc_srgbEncode(vc_fitLuminance(u_surface.rgb)) * u_surface.a, u_surface.a);
    }
    """

    /// The same flat surface shading for every class, with the class in a trailing comment so that each class has its
    /// own cached program (releasing one renderer must not delete another class's program).
    nonisolated static func program(_ partClass: Int) -> LitProgramSource {
        LitProgramSource.expanded(vertex: vertex, fragment: fragment + "\n// class \(partClass)\n",
                                  vertexName: "translucent-test-vertex",
                                  fragmentName: "translucent-test-fragment-\(partClass)")
    }

    /// The pixel `render` leaves where the drawing blitted nothing.
    nonisolated static let notBlitted: SIMD4<UInt8> = SIMD4<UInt8>(0, 255, 255, 255)

    let drawing: LitPartDrawing<String> = LitPartDrawing<String>(label: "translucent-test",
                                                                 programs: TranslucentScene.program)
    /// The surface of each class.
    var surfaces: [Int: Surface] = [:]
    /// The class order of every draw.
    var order: [Int] = []
    /// Run in the uniforms closure after the surface is set, with the part's key.
    var closureExtra: ((String) -> Void)?
    /// The state after the last draw, returned or thrown.
    var left: LeftState?
    /// The description of the last thrown draw, or nil.
    var failure: String?

    func setup(_ context: RenderContext) throws {
        drawing.markNeedsSync()
    }

    func resize(_ context: RenderContext) {}

    func render(_ context: RenderContext, frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        // A colour no surface has, so a frame that is not blitted is recognised (`notBlitted`).
        vcglClearColor(0, 1, 1, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        do {
            try drawing.draw(context: context, order: order) { (key: String, partClass: Int, p: ShaderProgram) in
                let surface: Surface = self.surfaces[partClass] ?? Surface(linear: .zero, opacity: 1)
                let value: SIMD4<Float> = SIMD4<Float>(Float(surface.linear.x), Float(surface.linear.y),
                                                       Float(surface.linear.z), Float(surface.opacity))
                p.set("u_surface", value)
                self.closureExtra?(key)
            }
            left = LeftState.read(context)
        } catch {
            left = LeftState.read(context)
            failure = "\(error)"
            drawing.release()
        }
    }

    func teardown(_ context: RenderContext) {
        drawing.release()
    }
}

@Suite(.serialized) @MainActor struct LitPartTranslucentTests {
    static let size: Int = 64
    /// The largest allowed difference between a GPU byte and the twin's rounded byte.
    static let tolerance: Int = 2
    /// The clear colour of every scene (encoded, opaque).
    static let clear: SIMD3<Double> = SIMD3<Double>(0, 0, 1)

    /// Class 0: translucent violet unless a test says otherwise. Classes 1, 2, 3: opaque red, green and grey. Class 4:
    /// translucent amber.
    fileprivate static let surfaces: [Int: Surface] = [
        0: Surface(linear: SIMD3<Double>(0.4, 0.05, 0.6), opacity: 0.5),
        1: Surface(linear: SIMD3<Double>(1, 0, 0), opacity: 1),
        2: Surface(linear: SIMD3<Double>(0, 1, 0), opacity: 1),
        3: Surface(linear: SIMD3<Double>(0.2, 0.2, 0.2), opacity: 1),
        4: Surface(linear: SIMD3<Double>(0.8, 0.5, 0.02), opacity: 0.4)
    ]

    /// A square of half side `half` centred at (`x`, 0) at clip depth `z` (−1 near … 1 far), counter-clockwise, or
    /// clockwise with `clockwise`.
    static func quad(half: Double, x: Double = 0, z: Double, clockwise: Bool = false) -> Mesh {
        var mesh: Mesh = Mesh.plane()
        var moved: [Vec3] = []
        for p in mesh.positions {
            moved.append(Vec3(p.x * 2 * half + x, p.y * 2 * half, z))
        }
        mesh.positions = moved
        if clockwise { mesh.indices.reverse() }
        return mesh
    }

    private static func makeScene(_ parts: [LitPart<String>], order: [Int], translucent: Set<Int>) -> TranslucentScene {
        let scene: TranslucentScene = TranslucentScene()
        scene.surfaces = surfaces
        scene.order = order
        scene.drawing.clearColor = Vec4(clear.x, clear.y, clear.z, 1)
        scene.drawing.translucentClasses = translucent
        scene.drawing.update(parts)
        return scene
    }

    private static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    private static func finish(_ host: RenderHost, _ scene: TranslucentScene) {
        host.destroy()
        #expect(scene.drawing.gpuParts == 0, "teardown released the parts")
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }

    /// The encoded colour of an opaque surface: encode(fit(c)).
    private static func opaque(_ partClass: Int) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(surfaces[partClass]?.linear ?? .zero))
    }

    /// The twin line: encode(fit(c)) · a + dst · (1 − a).
    private static func over(_ surface: Surface, _ dst: SIMD3<Double>) -> SIMD3<Double> {
        LitShading.encode(LitShading.fitted(surface.linear)) * surface.opacity + dst * (1 - surface.opacity)
    }

    /// The largest channel difference between a pixel and an encoded colour, the alpha against 255 included.
    private static func difference(_ pixel: SIMD4<UInt8>, _ want: SIMD3<Double>) -> Int {
        var worst: Int = abs(Int(pixel.w) - 255)
        for c in 0..<3 {
            let byte: Int = Int((min(max(want[c], 0), 1) * 255).rounded())
            worst = max(worst, abs(Int(pixel[c]) - byte))
        }
        return worst
    }

    private static func centre(_ image: StillImage) -> SIMD4<UInt8> {
        image.pixel(x: image.width / 2, y: image.height / 2)
    }

    /// Three opaque parts: the property untouched, set to [], and set to a class that is not drawn give equal bytes,
    /// and the colours are those of `LitPartDrawingTests` (near red over far green, the clear colour outside).
    @Test func emptySetIsByteEqual() throws {
        let parts: [LitPart<String>] = [
            LitPart(key: "near", mesh: Self.quad(half: 0.4, z: -0.5), programClass: 1),
            LitPart(key: "far", mesh: Self.quad(half: 0.9, z: 0.5), programClass: 2),
            LitPart(key: "side", mesh: Self.quad(half: 0.1, x: 0.7, z: 0, clockwise: true), programClass: 3)
        ]
        let scene: TranslucentScene = TranslucentScene()
        scene.surfaces = Self.surfaces
        scene.order = [1, 2, 3]
        scene.drawing.clearColor = Vec4(Self.clear.x, Self.clear.y, Self.clear.z, 1)
        scene.drawing.update(parts)
        let host: RenderHost = try RenderHost(scene: scene)
        #expect(scene.drawing.translucentClasses.isEmpty, "the default is no translucent class")
        let untouched: StillImage = try Self.still(host)
        scene.drawing.translucentClasses = []
        let empty: StillImage = try Self.still(host)
        #expect(untouched == empty, "an empty set changes no byte")
        scene.drawing.translucentClasses = [0]
        let other: StillImage = try Self.still(host)
        #expect(untouched == other, "a class that no part has changes no byte")
        #expect(Self.centre(untouched) == SIMD4<UInt8>(255, 0, 0, 255), "\(Self.centre(untouched))")
        #expect(untouched.pixel(x: 4, y: 4) == SIMD4<UInt8>(0, 255, 0, 255), "\(untouched.pixel(x: 4, y: 4))")
        #expect(untouched.pixel(x: 0, y: 0) == SIMD4<UInt8>(0, 0, 255, 255), "\(untouched.pixel(x: 0, y: 0))")
        let side: SIMD4<UInt8> = untouched.pixel(x: 54, y: 32)
        #expect(Self.difference(side, Self.opaque(3)) <= Self.tolerance, "a clockwise opaque quad draws: \(side)")
        #expect(scene.drawing.partBuilds == 3, "changing the set rebuilds nothing")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// A translucent quad over three opaque colours equals the twin line at opacities 0.3, 0.5 and 1.
    @Test func premultipliedComposite() throws {
        let columns: [(partClass: Int, x: Int, centre: Double)] = [(1, 12, -0.6), (2, 32, 0), (3, 51, 0.6)]
        var parts: [LitPart<String>] = [
            LitPart(key: "glass", mesh: Self.quad(half: 0.95, z: -0.5), programClass: 0)
        ]
        for column in columns {
            parts.append(LitPart(key: "opaque-\(column.partClass)",
                                 mesh: Self.quad(half: 0.25, x: column.centre, z: 0.5), programClass: column.partClass))
        }
        let scene: TranslucentScene = Self.makeScene(parts, order: [1, 2, 3, 0], translucent: [0])
        let host: RenderHost = try RenderHost(scene: scene)
        let opacities: [Double] = [0.3, 0.5, 1]
        for opacity in opacities {
            let glass: Surface = Surface(linear: SIMD3<Double>(0.4, 0.05, 0.6), opacity: opacity)
            scene.surfaces[0] = glass
            let image: StillImage = try Self.still(host)
            for column in columns {
                let pixel: SIMD4<UInt8> = image.pixel(x: column.x, y: 32)
                let want: SIMD3<Double> = Self.over(glass, Self.opaque(column.partClass))
                #expect(Self.difference(pixel, want) <= Self.tolerance,
                        "opacity \(opacity) over class \(column.partClass): \(pixel), twin \(want * 255)")
            }
            let overClear: SIMD4<UInt8> = image.pixel(x: 32, y: 4)
            #expect(Self.difference(overClear, Self.over(glass, Self.clear)) <= Self.tolerance,
                    "opacity \(opacity) over the clear colour: \(overClear)")
        }
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// Two overlapping translucent quads of one class each, in `farToNear` order, equal the twin applied twice; the
    /// reversed order gives another picture.
    @Test func twoLayersFarToNear() throws {
        let near: LitPart<String> = LitPart(key: "near", mesh: Self.quad(half: 0.6, z: -0.5), programClass: 0)
        let far: LitPart<String> = LitPart(key: "far", mesh: Self.quad(half: 0.6, z: 0.5), programClass: 4)
        let parts: [LitPart<String>] = [near, far]
        let depths: [Int] = SphereFraming.farToNear([Vec3(0, 0, -0.5), Vec3(0, 0, 0.5)], eye: Vec3(0, 0, -10))
        #expect(depths == [1, 0], "clip depth 0.5 is the farther")
        var classes: [Int] = []
        for index in depths { classes.append(parts[index].programClass) }
        let scene: TranslucentScene = Self.makeScene(parts, order: classes, translucent: [0, 4])
        let host: RenderHost = try RenderHost(scene: scene)
        let nearSurface: Surface = try #require(Self.surfaces[0])
        let farSurface: Surface = try #require(Self.surfaces[4])
        let ordered: StillImage = try Self.still(host)
        let want: SIMD3<Double> = Self.over(nearSurface, Self.over(farSurface, Self.clear))
        #expect(Self.difference(Self.centre(ordered), want) <= Self.tolerance,
                "\(Self.centre(ordered)), twin \(want * 255)")
        scene.order = classes.reversed()
        let reversed: StillImage = try Self.still(host)
        #expect(Self.difference(Self.centre(reversed), want) > 10, "the wrong order shows: \(Self.centre(reversed))")

        // Two parts of one class follow the part order.
        scene.surfaces[0] = nearSurface
        scene.order = [0]
        let sameClass: [LitPart<String>] = [
            LitPart(key: "far", mesh: Self.quad(half: 0.6, z: 0.5), programClass: 0),
            LitPart(key: "near", mesh: Self.quad(half: 0.6, z: -0.5), programClass: 0)
        ]
        scene.drawing.update(sameClass)
        let stacked: StillImage = try Self.still(host)
        let twice: SIMD3<Double> = Self.over(nearSurface, Self.over(nearSurface, Self.clear))
        #expect(Self.difference(Self.centre(stacked), twice) <= Self.tolerance, "\(Self.centre(stacked))")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// A translucent quad behind an opaque one changes no pixel.
    @Test func depthTestedAgainstOpaque() throws {
        let opaque: LitPart<String> = LitPart(key: "opaque", mesh: Self.quad(half: 0.6, z: 0), programClass: 1)
        let behind: LitPart<String> = LitPart(key: "behind", mesh: Self.quad(half: 0.4, z: 0.5), programClass: 0)
        let scene: TranslucentScene = Self.makeScene([opaque], order: [1, 0], translucent: [0])
        let host: RenderHost = try RenderHost(scene: scene)
        let alone: StillImage = try Self.still(host)
        scene.drawing.update([opaque, behind])
        let both: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 2, "the hidden quad was drawn")
        #expect(alone == both, "an opaque quad hides the translucent one behind it")
        #expect(Self.difference(Self.centre(both), Self.opaque(1)) <= Self.tolerance)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// The parts of the depth write tests: a translucent quad nearer than an opaque one, drawn first.
    private static func nearGlassFirst() -> [LitPart<String>] {
        let parts: [LitPart<String>] = [
            LitPart(key: "glass", mesh: quad(half: 0.6, z: -0.5), programClass: 0),
            LitPart(key: "opaque", mesh: quad(half: 0.4, z: 0.5), programClass: 1)
        ]
        return parts
    }

    /// An opaque quad drawn after a nearer translucent one, in the caller's order, shows its full colour.
    @Test func writesNoDepth() throws {
        let scene: TranslucentScene = Self.makeScene(Self.nearGlassFirst(), order: [0, 1], translucent: [0])
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try Self.still(host)
        #expect(Self.difference(Self.centre(image), Self.opaque(1)) <= Self.tolerance, "\(Self.centre(image))")
        let glass: Surface = try #require(Self.surfaces[0])
        let rim: SIMD4<UInt8> = image.pixel(x: 15, y: 32)
        #expect(Self.difference(rim, Self.over(glass, Self.clear)) <= Self.tolerance, "the glass was drawn: \(rim)")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// A clockwise quad of a translucent class draws nothing; the same quad in an opaque class draws.
    @Test func cullsBackFaces() throws {
        let turned: Mesh = Self.quad(half: 0.6, z: 0, clockwise: true)
        let scene: TranslucentScene = Self.makeScene([LitPart(key: "turned", mesh: turned, programClass: 0)],
                                                     order: [0], translucent: [0])
        let host: RenderHost = try RenderHost(scene: scene)
        let culled: StillImage = try Self.still(host)
        #expect(scene.drawing.gpuParts == 1)
        var touched: Int = 0
        for y in 0..<culled.height {
            for x in 0..<culled.width where culled.pixel(x: x, y: y) != SIMD4<UInt8>(0, 0, 255, 255) { touched += 1 }
        }
        #expect(touched == 0, "\(touched) pixels of a back face")
        scene.surfaces[0] = Surface(linear: SIMD3<Double>(1, 0, 0), opacity: 1)
        scene.drawing.translucentClasses = []
        let opaque: StillImage = try Self.still(host)
        #expect(Self.centre(opaque) == SIMD4<UInt8>(255, 0, 0, 255), "\(Self.centre(opaque))")
        #expect(scene.drawing.partBuilds == 1, "changing the set rebuilds nothing")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// A uniforms closure that switches the depth mask on changes no byte: the drawing writes the mask after it.
    @Test func closureCannotEnableDepthWrites() throws {
        let scene: TranslucentScene = Self.makeScene(Self.nearGlassFirst(), order: [0, 1], translucent: [0])
        let host: RenderHost = try RenderHost(scene: scene)
        let plain: StillImage = try Self.still(host)
        var calls: Int = 0
        scene.closureExtra = { (_: String) -> Void in
            calls += 1
            vcglDepthMask(GLboolean(GL_TRUE))
        }
        let forced: StillImage = try Self.still(host)
        #expect(calls == 2)
        #expect(plain == forced, "the closure's mask has no effect on a translucent class")
        #expect(Self.difference(Self.centre(forced), Self.opaque(1)) <= Self.tolerance, "\(Self.centre(forced))")
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }

    /// After a draw, after a throw of the sync seam and after a throw in the middle of a draw (the owned target bound,
    /// the depth mask left off by an opaque closure), the depth mask is on, blend, cull and depth test are
    /// off, and the caller's framebuffer and viewport are bound; a throw blits nothing.
    @Test func stateRestored() throws {
        let scene: TranslucentScene = Self.makeScene(Self.nearGlassFirst(), order: [1, 0], translucent: [0])
        // A small buffer budget lets the closure below make a rebuild fail; the two quads need 304 bytes.
        let budget: ResourceBudget = ResourceBudget(perKind: [.buffer: 4096])
        let host: RenderHost = try RenderHost(scene: scene, budget: budget)
        _ = try Self.still(host)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        #expect(scene.left == LeftState.restored, "after a draw: \(String(describing: scene.left))")

        // Mid-draw: the opaque part's closure switches the mask off, frees the glass renderer and fills the budget, so
        // the glass's rebuild inside `draw` throws.
        scene.left = nil
        var hog: GPUBuffer?
        let resources: ResourceRegistry = host.resources
        scene.closureExtra = { (key: String) -> Void in
            guard key == "opaque", hog == nil else { return }
            vcglDepthMask(GLboolean(GL_FALSE))
            scene.drawing.renderer(for: "glass")?.release()
            hog = try? resources.makeBuffer(bytes: 3900, label: "translucent-test-hog")
        }
        let thrown: StillImage = try Self.still(host)
        #expect(hog != nil, "the budget was filled")
        #expect(scene.failure?.contains("overBudget") == true, "\(scene.failure ?? "no throw")")
        #expect(scene.left == LeftState.restored, "after a throw in the draw: \(String(describing: scene.left))")
        #expect(Self.centre(thrown) == TranslucentScene.notBlitted, "nothing is blitted after a throw")
        scene.closureExtra = nil
        if let hog { resources.release(hog) }

        // The sync seam.
        scene.left = nil
        scene.failure = nil
        scene.drawing.failAfterBuildsForTesting = scene.drawing.partBuilds + 1
        _ = try Self.still(host)
        #expect(scene.failure?.contains("refused by the test seam") == true, "\(scene.failure ?? "no throw")")
        #expect(scene.left == LeftState.restored, "after the seam's throw: \(String(describing: scene.left))")
        Self.finish(host, scene)
    }

    /// Reversing the parts rebuilds no renderer and no program, and changes the picture of two translucent layers.
    @Test func reorderRebuildsNothing() throws {
        let parts: [LitPart<String>] = [
            LitPart(key: "a", mesh: Self.quad(half: 0.6, z: 0.5), programClass: 0),
            LitPart(key: "b", mesh: Self.quad(half: 0.4, z: 0), programClass: 0),
            LitPart(key: "c", mesh: Self.quad(half: 0.2, z: -0.5), programClass: 0)
        ]
        let scene: TranslucentScene = Self.makeScene(parts, order: [0], translucent: [0])
        var drawn: [String] = []
        scene.closureExtra = { (key: String) -> Void in drawn.append(key) }
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try Self.still(host)
        #expect(drawn == ["a", "b", "c"])
        #expect(scene.drawing.partBuilds == 3)
        #expect(scene.drawing.programBuilds == 1)
        drawn = []
        scene.drawing.update(parts.reversed())
        _ = try Self.still(host)
        #expect(drawn == ["c", "b", "a"], "the parts are drawn in the new order")
        #expect(scene.drawing.partBuilds == 3, "a new order rebuilds nothing")
        #expect(scene.drawing.programBuilds == 1)
        #expect(scene.drawing.retiredCount == 0)
        #expect(scene.failure == nil, "\(scene.failure ?? "")")
        Self.finish(host, scene)
    }
}
#endif
