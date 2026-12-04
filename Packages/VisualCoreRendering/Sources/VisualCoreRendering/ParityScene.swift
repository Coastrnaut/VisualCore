// ParityScene — feature R03-G04-09 T-R03G0409-006 (agent D) (research D9, lift L7). The full-screen pass of one
// shading-parity fragment that Ripple Clockwork (R03-G02-05), Harmonic Helix (R03-G01-05), Prism Symphony
// (R03-G03-05) and Harmonic Archipelago (R03-G04-05) each carried as a test-local `<Game>LookParityScene`, equal but
// for the call that binds the game's look uniforms; that call is now the `setUniforms` closure. The fragment is
// compiled the way `FullScreenShaderScene` compiles (its vertex source, the VisualCore include library); `u_resolution`
// is bound in pixels, then `setUniforms`, then one full-screen triangle is drawn. A failed build is named through
// `errorMessage` and the frame is cleared to opaque black. No clock, no random source.
import CVisualCoreGL
import VisualCoreShaderSource

/// A full-screen pass of one fragment with `u_resolution` and the caller's uniforms bound: the shared scene of the
/// games' GPU-against-twin parity grids (R03-G04-09 L7).
///
/// Lifecycle: `setup` compiles (failures go to `errorMessage`, never thrown), `resize` records the pixel size,
/// `render` draws three vertices or clears to black when the program did not build, `teardown` releases the
/// program. Cost: one program, one draw per frame. Deterministic for a deterministic `setUniforms`.
@MainActor
public final class ParityScene: RenderScene {
    /// The fragment shader source (GLSL ES 3.00 body; includes resolved from `ShaderBundle.visualCoreIncludes`).
    public let fragment: String
    /// The fragment's name in diagnostics, for example "ha-parity-stone.frag".
    public let name: String
    /// The first compile diagnostic as `file:line: message`, else "<name>: <error>"; nil after a good build.
    public private(set) var errorMessage: String?

    private let setUniforms: @MainActor (ShaderProgram) -> Void
    private var program: ShaderProgram?
    private var size: SIMD2<Float> = SIMD2<Float>(1, 1)

    /// A scene drawing `fragment` (named `name` in diagnostics); `setUniforms` is called every frame after the
    /// program is in use and `u_resolution` is bound, to bind the game's look (for example
    /// `{ HarmonicArchipelagoShaders.setLookUniforms($0, look: look, partClass: partClass) }`). Cost: O(1).
    public init(fragment: String, name: String, setUniforms: @escaping @MainActor (ShaderProgram) -> Void) {
        self.fragment = fragment
        self.name = name
        self.setUniforms = setUniforms
    }

    /// The live GPU parts of the scene: 1 while the program is built, else 0 (for `RenderMemoryCycle` and
    /// `GoldenFrameRender`). Cost: O(1).
    public var gpuParts: Int { program == nil ? 0 : 1 }

    /// Records the pixel size and compiles the program; a failure is stored in `errorMessage`, never thrown.
    public func setup(_ context: RenderContext) throws {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
        do {
            program = try context.resources.program(vertex: FullScreenShaderScene.vertexSource, fragment: fragment,
                                                    library: ShaderBundle.visualCoreIncludes,
                                                    vertexName: "fullscreen.vert", fragmentName: name)
            errorMessage = nil
        } catch let ShaderError.compile(diagnostics) {
            errorMessage = diagnostics.first.map { "\($0.file):\($0.line): \($0.message)" } ?? "\(name): compile"
        } catch {
            errorMessage = "\(name): \(error)"
        }
    }

    /// Records the new pixel size for `u_resolution`.
    public func resize(_ context: RenderContext) {
        size = SIMD2<Float>(Float(max(1, context.pixelWidth)), Float(max(1, context.pixelHeight)))
    }

    /// Binds `u_resolution` and the caller's uniforms and draws the full-screen triangle, or clears to opaque black
    /// when the program did not build.
    public func render(_ context: RenderContext, frame: FrameInfo) throws {
        guard let program else {
            vcglClearColor(0, 0, 0, 1)
            vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
            return
        }
        program.use()
        program.set("u_resolution", size)
        setUniforms(program)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 3)
    }

    /// Releases the program.
    public func teardown(_ context: RenderContext) {
        if let program { context.resources.release(program) }
        program = nil
    }
}
