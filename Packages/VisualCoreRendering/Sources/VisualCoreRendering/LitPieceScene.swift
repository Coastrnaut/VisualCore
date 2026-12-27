// LitPieceScene — feature R04-F05 T-R04F05-006 (agent D) (FR-R04F05-012; contract
// specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §Lift for the tests; research D9; CLAUDE.md
// rule 13). The scene that draws lit pieces through their own vertex stages, lifted from the five copies in the parity
// tests of Aurora Geode, Phase Garden, Time-Lock Labyrinth, Moire Observatory and Pendulum Timeglass: one
// `LitPartDrawing<Int>`, the camera frame of `LitProgramUniforms` and the caller's uniforms. Those five keep their
// copies. Test support: compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`, because no app, scene or experience
// draws through it. No clock, no random source, no new GLSL beyond the white fragment.
#if DEBUG || VISUALCORE_AUTOMATION
import VisualCoreMath

/// Test support. A render scene that draws keyed lit pieces through one camera: the shared scene of vertex-stage and
/// still tests.
///
/// Lifecycle: `setup` marks the pieces for a build, `render` syncs and draws, `teardown` releases. A failed build or
/// draw releases everything and is thrown on. Cost: as `LitPartDrawing.draw`. Deterministic for deterministic closures.
@MainActor
public final class LitPieceScene: RenderScene {
    /// A fragment stage that writes opaque white, for tests that measure only where a vertex stage draws.
    public static let whiteFragment: String = """
    precision highp float;
    out vec4 color;
    void main() { color = vec4(1.0); }

    """

    /// The camera of the next frame.
    public var camera: OrbitCamera

    private let order: [Int]
    private let uniforms: @MainActor (Int, Int, ShaderProgram) -> Void
    private let parts: LitPartDrawing<Int>

    /// A scene labelled `label` that draws the classes of `order` in turn on black; `programs` gives the source of a
    /// class, `uniforms(key, class, program)` binds a piece after `u_mvp` and `u_eye`. Makes no GL call. Cost: O(1).
    public init(label: String, camera: OrbitCamera, order: [Int],
                programs: @escaping (Int) -> LitProgramSource,
                uniforms: @escaping @MainActor (Int, Int, ShaderProgram) -> Void) {
        self.camera = camera
        self.order = order
        self.uniforms = uniforms
        self.parts = LitPartDrawing<Int>(label: label, programs: programs)
    }

    /// Replaces the pieces; built on the next frame. Makes no GL call. Cost: O(1).
    public func show(_ pieces: [LitPart<Int>]) {
        parts.update(pieces)
    }

    /// The part renderers now built (0 after `teardown`). Cost: O(1).
    public var gpuParts: Int { parts.gpuParts }

    /// Marks the pieces for a build on the new context. Throws nothing.
    public func setup(_ context: RenderContext) throws {
        parts.markNeedsSync()
    }

    /// Does nothing: every frame reads the size of its context.
    public func resize(_ context: RenderContext) {}

    /// Binds the camera and the caller's uniforms and draws the pieces; throws what `LitPartDrawing.draw` throws.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        let view: LitCameraFrame = LitProgramUniforms.frame(camera, width: context.pixelWidth,
                                                            height: context.pixelHeight)
        do {
            try parts.draw(context: context, order: order) { (key: Int, programClass: Int, program: ShaderProgram) in
                LitProgramUniforms.setCamera(program, mvp: view.mvp, eye: view.eye)
                uniforms(key, programClass, program)
            }
        } catch {
            parts.release()
            throw error
        }
    }

    /// Releases every GPU object.
    public func teardown(_ context: RenderContext) {
        parts.release()
    }
}
#endif
