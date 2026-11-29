// ErosionPainterBoardScene - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-001 ... 004, 007, 010; clarifications
// Q1-Q3). Draws one `ErosionPainterSceneSnapshot` at one tier through the real GL path: the sky-low clear; the board
// mesh (`ErosionPainterSceneGeometry.board`: the sky backdrop, the bedrock plate, the terrain cell by cell back to
// front with its skirt, walls or bevelled rims, top, sediment, basin hatching, canyon marks, ridge, water streaks, pool
// and falling rain, then the outlet notches, the clouds, the weather particles, the ledger gauge, the pips and the
// actions bars, in the geometry's painter's order) with `ErosionPainterShaders.board*`, premultiplied, with `u_time`
// (the presentation time wrapped by `shaderTime`), `u_motion` (0 under Reduce Motion, so the dashes, the falling rain,
// the weather and the sky drift stand still) and `u_won` (1 on a won level, brightening the water and the outlets); and
// the tier's glow shells (around the outlet notches, the pools and, on a won level, the canyon outlines) with the glow
// program, additive and last (level-0 two shells, level-1 one, level-2 none), the gain capped by `u_glowLimit` (the
// Reduce Flashing cap). The meshes do not depend on the time, so they are rebuilt only when what they read changes: the
// level, the arrangement (and so the report), the shown epoch, the stage, the failure, the actions left, the tier, the
// aspect or the fallback. Depth and blend state as Mycelium Architect's scene (feature 513): depth testing off (the
// window surface carries no depth buffer) and no face culling; the geometry emits its triangles in painter's order and
// a flat quad's cut-out outside its shape has coverage 0 (premultiplied zero), leaving what is beneath unchanged. If a
// program fails, the scene falls back to the level-2 board drawn unlit with the shared `MeshRenderer`
// (`ErosionPainterSceneGeometry.fallback`: ambient 1, the palette colours, the broken marks included) and keeps the
// reason; nothing here can reach the kernel. A zero-sized drawable is cleared and nothing else is drawn. Modelled on
// `MyceliumArchitectBoardScene` (feature 513).
// Feature 524 (R02-G23-04) T-R02G2304-006 (FR-R02G2304-002, 005, 006, 008, 013): the scene draws with the snapshot's
// view orbit, `snapshot.orbit.camera(aspect:)` (at the authored orbit the fixed camera of R02-G23-03, bit for bit), the
// camera the picker reads, so drawing and picking agree; the meshes also depend on the snapshot's presentation state
// (the dashed ghost streaks of an accepted preview, the inspection ring and the orbit's drawn eye and backdrop, all
// built by the geometry from the snapshot), so a change of the preview, the inspected cell or the orbit rebuilds them.
// The orbit last drawn is kept for diagnostics.
#if os(iOS)
import ErosionPainterCore
import Foundation
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// The GL scene of Erosion Painter.
@MainActor
final class ErosionPainterBoardScene {
    /// Why the scene draws the fallback; nil while the shader programs work.
    private(set) var fallbackReason: String?
    /// The board fragment source (the tests' seam replaces it with a broken one before setup).
    var boardFragment: String = ErosionPainterShaders.boardFragment
    /// Whether the dashes, the falling rain, the weather and the sky drift stand still (Reduce Motion): `u_motion` 0.
    var reducedMotion: Bool = false
    /// Whether the glow gain is capped (Reduce Flashing).
    var reducedFlash: Bool = false
    /// How many times the board mesh was built (tests: it is not rebuilt while nothing it reads changes).
    private(set) var boardBuilds: Int = 0
    /// How many times the glow mesh was built (tests).
    private(set) var glowBuilds: Int = 0
    /// The `u_time` value of the last frame drawn by the shader path (tests; it still advances under Reduce Motion,
    /// where `u_motion` 0 keeps everything still).
    private(set) var lastShaderTime: Double = 0
    /// The view orbit of the last frame drawn (feature 524; diagnostics and tests).
    private(set) var orbit: ErosionPainterViewOrbit = .authored

    /// The glow limit passed normally (no cap below the glow program's highest gain).
    static let standardGlowLimit: Double = ErosionPainterShaders.maxGlowGain
    /// The Reduce Flashing cap on the glow gain (the shared limit 0.5 of the round-two games).
    static let glowGainCap: Double = 0.5
    /// The glow gain base added to ``glowGainPerShell`` times the shells at a tier with glow shells.
    static let glowGainBase: Double = 0.5
    /// The glow gain per glow shell (level-0: 2 shells, level-1: 1).
    static let glowGainPerShell: Double = 0.5

    /// The glow gain passed as `u_glowGain` at `tier`: ``glowGainBase`` + ``glowGainPerShell`` times its glow shells,
    /// capped at the glow program's highest gain, or 0 without glow shells (level-2): level-0 1.5, level-1 1.0,
    /// level-2 0.
    static func glowGain(for tier: ErosionPainterTier) -> Double {
        guard tier.glowShells > 0 else { return 0 }
        return min(glowGainBase + glowGainPerShell * Double(tier.glowShells), ErosionPainterShaders.maxGlowGain)
    }

    /// The glow limit passed as `u_glowLimit`: ``standardGlowLimit``, or ``glowGainCap`` under Reduce Flashing.
    static func glowLimit(reduceFlashing: Bool) -> Double {
        reduceFlashing ? glowGainCap : standardGlowLimit
    }

    /// The value passed as `u_motion`: 0 under Reduce Motion, else 1.
    static func motion(reduceMotion: Bool) -> Double { reduceMotion ? 0 : 1 }

    /// The time passed as `u_time`: `time` wrapped into 0 ..< `ErosionPainterShaders.timeWrap` (non-finite or negative
    /// counts as 0), keeping float precision on long sessions.
    static func shaderTime(_ time: Double) -> Double {
        guard time.isFinite, time > 0 else { return 0 }
        return time.truncatingRemainder(dividingBy: ErosionPainterShaders.timeWrap)
    }

    /// What the meshes depend on: everything of the snapshot that the geometry reads, the tier and the fallback (the
    /// report follows from the level and the arrangement); since feature 524 also the preview, the inspected cell and
    /// the orbit.
    private struct GeometryKey: Equatable {
        /// The level number.
        let levelNumber: Int
        /// The arrangement (edits and placed clouds).
        let arrangement: ErosionPainterArrangement
        /// The shown epoch.
        let shownEpoch: Int
        /// The stage.
        let stage: ErosionPainterStage
        /// The failure.
        let failure: ErosionPainterFailure?
        /// The actions left.
        let actionsLeft: Int
        /// The tier index.
        let tier: Int
        /// Whether the fallback is drawn.
        let fallback: Bool
        /// The previewed change and its verdict (feature 524: the ghost streaks).
        let preview: ErosionPainterPreview?
        /// The inspected cell (feature 524: the inspection ring).
        let inspected: ErosionPainterCell?
        /// The view orbit (feature 524: the drawn eye and the backdrop face it).
        let orbit: ErosionPainterViewOrbit
    }

    /// The registry the GPU objects are made in.
    private var registry: ResourceRegistry?
    /// The board program's renderer.
    private var boardRenderer: ShaderMeshRenderer?
    /// The glow program's renderer (nil without glow shells).
    private var glowRenderer: ShaderMeshRenderer?
    /// The unlit fallback renderers.
    private var fallbackRenderers: [MeshRenderer] = []
    /// The key the meshes were built for.
    private var geometryKey: GeometryKey?
    /// The drawable's width over its height.
    private var aspect: Double = 1.0

    /// Records the registry and the view's aspect.
    func setup(_ context: RenderContext) {
        registry = context.resources
        resize(context)
    }

    /// Records the new aspect; the camera follows on the next draw. The meshes face the drawn eye of the snapshot's
    /// orbit, so they are rebuilt only when the aspect really changed (or the orbit, see the geometry key).
    func resize(_ context: RenderContext) {
        let next: Double = Double(max(1, context.pixelWidth)) / Double(max(1, context.pixelHeight))
        if next != aspect { geometryKey = nil }
        aspect = next
    }

    /// Releases every GPU object; the next draw rebuilds them (memory warning, teardown).
    func release() {
        boardRenderer?.release()
        glowRenderer?.release()
        for renderer in fallbackRenderers { renderer.release() }
        boardRenderer = nil
        glowRenderer = nil
        fallbackRenderers = []
        geometryKey = nil
    }

    /// The number of GPU objects the scene holds: 0 after ``release()`` and positive after a frame was drawn.
    var liveObjectCount: Int {
        var count: Int = fallbackRenderers.count
        if boardRenderer != nil { count += 1 }
        if glowRenderer != nil { count += 1 }
        return count
    }

    /// The glow limit passed as `u_glowLimit`.
    var glowLimit: Double { Self.glowLimit(reduceFlashing: reducedFlash) }

    /// The motion passed as `u_motion`: 0 under Reduce Motion, else 1.
    var motion: Double { Self.motion(reduceMotion: reducedMotion) }

    /// Draws `snapshot` at `tier` into `context`'s framebuffer.
    func render(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier, context: RenderContext,
                frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let sky: Vec4 = ErosionPainterPalette.skyLow
        let clear = ClearColorScene(red: Float(sky.x), green: Float(sky.y), blue: Float(sky.z))
        try clear.render(context, frame: frame)
        guard context.pixelWidth > 0, context.pixelHeight > 0 else { return }
        aspect = Double(context.pixelWidth) / Double(context.pixelHeight)
        // The snapshot's orbit (feature 524): the camera the picker reads; the authored orbit is R02-G23-03's camera.
        orbit = snapshot.orbit
        let camera: ErosionPainterCamera = snapshot.orbit.camera(aspect: aspect)
        let next: GeometryKey = key(snapshot, tier: tier)
        if next != geometryKey { try rebuild(snapshot, tier: tier) }
        geometryKey = key(snapshot, tier: tier)
        if fallbackReason != nil {
            try drawFallback(camera)
            return
        }
        let won: Float = snapshot.isWon ? 1 : 0
        let time: Double = Self.shaderTime(snapshot.time)
        lastShaderTime = time
        try drawBoard(camera, time: time, won: won)
        // The glow gain is 0 without glow shells (level-2), where the glow mesh is also empty.
        let gain: Double = Self.glowGain(for: tier)
        guard gain > 0 else { return }
        try drawGlow(camera, gain: gain, won: won)
    }

    /// The geometry key of `s` at `tier`.
    private func key(_ s: ErosionPainterSceneSnapshot, tier: ErosionPainterTier) -> GeometryKey {
        GeometryKey(levelNumber: s.levelNumber, arrangement: s.arrangement, shownEpoch: s.shownEpoch, stage: s.stage,
                    failure: s.failure, actionsLeft: s.actionsLeft, tier: tier.index, fallback: fallbackReason != nil,
                    preview: s.preview, inspected: s.inspected, orbit: s.orbit)
    }

    /// Rebuilds the GPU objects for `snapshot` at `tier`: the two programs, or the unlit fallback.
    private func rebuild(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier) throws {
        guard let registry else { return }
        let keepFallback: String? = fallbackReason
        release()
        fallbackReason = keepFallback
        if fallbackReason == nil {
            do {
                let board: Mesh = ErosionPainterSceneGeometry.board(snapshot, tier: tier)
                boardRenderer = try Self.renderer(board, vertex: ErosionPainterShaders.boardVertex,
                                                  fragment: boardFragment, name: "erosion-painter-board",
                                                  registry: registry)
                boardBuilds += 1
                let glow: Mesh = ErosionPainterSceneGeometry.glow(snapshot, tier: tier)
                glowBuilds += 1
                if !glow.indices.isEmpty {
                    glowRenderer = try Self.renderer(glow, vertex: ErosionPainterShaders.glowVertex,
                                                     fragment: ErosionPainterShaders.glowFragment,
                                                     name: "erosion-painter-glow", registry: registry)
                }
                return
            } catch {
                release()
                fallbackReason = "erosion-painter shader: \(error)"
            }
        }
        // Fallback: the level-2 board, unlit, with its palette colours (the broken marks included; level-2 has no
        // glow and no weather).
        let part: ErosionPainterColouredMesh = ErosionPainterSceneGeometry.fallback(snapshot)
        if !part.mesh.indices.isEmpty {
            var mesh: Mesh = part.mesh
            // The normal slot carries shader data (quad-local coordinates, plane offsets); lighting is off (ambient 1),
            // so every vertex gets a real normal and the fallback reads the colour stream.
            mesh.normals = Array(repeating: Vec3(0, 0, 1), count: mesh.positions.count)
            let renderer: MeshRenderer = try MeshRenderer(mesh: mesh, colors: part.colours, registry: registry)
            renderer.ambient = 1
            fallbackRenderers.append(renderer)
        }
        boardBuilds += 1
    }

    /// A shader mesh renderer for `mesh` with the named program.
    private static func renderer(_ mesh: Mesh, vertex: String, fragment: String, name: String,
                                 registry: ResourceRegistry) throws -> ShaderMeshRenderer {
        try ShaderMeshRenderer(mesh: mesh, vertex: vertex, fragment: fragment, registry: registry,
                               vertexName: name + ".vert", fragmentName: name + ".frag")
    }

    /// Draws the board mesh: `u_mvp`, `u_time`, `u_motion` and `u_won`.
    private func drawBoard(_ camera: ErosionPainterCamera, time: Double, won: Float) throws {
        guard let boardRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let motion: Float = Float(motion)
        try boardRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(ErosionPainterShaders.mvpUniform, matrix4: mvp)
            p.set(ErosionPainterShaders.timeUniform, Float(time))
            p.set(ErosionPainterShaders.motionUniform, motion)
            p.set(ErosionPainterShaders.wonUniform, won)
        }
    }

    /// Draws the glow additively: `u_mvp`, `u_glowGain`, `u_glowLimit` and `u_won`.
    private func drawGlow(_ camera: ErosionPainterCamera, gain: Double, won: Float) throws {
        guard let glowRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let limit: Float = Float(glowLimit)
        try glowRenderer.draw(blend: .additive, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(ErosionPainterShaders.mvpUniform, matrix4: mvp)
            p.set(ErosionPainterShaders.glowGainUniform, Float(gain))
            p.set(ErosionPainterShaders.glowLimitUniform, limit)
            p.set(ErosionPainterShaders.wonUniform, won)
        }
    }

    /// Draws the unlit fallback.
    private func drawFallback(_ camera: ErosionPainterCamera) throws {
        for renderer in fallbackRenderers {
            try renderer.draw(model: .identity, view: .identity, projection: camera.viewProjection,
                              color: Vec4(1, 1, 1, 1), fog: nil)
        }
    }
}
#endif
