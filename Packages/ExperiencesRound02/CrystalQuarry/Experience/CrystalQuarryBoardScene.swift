// CrystalQuarryBoardScene — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-001 ... 004, 007, 010;
// clarifications Q1–Q3). Draws one `CrystalQuarrySceneSnapshot` at one tier through the real GL path: the quarry-low
// clear; the board mesh (`CrystalQuarrySceneGeometry.board`: the backdrop, the quarry floor, the parting grooves, the
// remaining pieces cell by cell with their sides, tops, bevels, fronts, chunk-edge and fracture lines, the seams, the
// gems, the plane lines, a failure's outline, the lifted pieces with their own lines, seams, gems and outlines, the
// sparkle, the dust, the gauge, the pips and the actions bars, in the geometry's painter's order) with
// `CrystalQuarryShaders.board*`, premultiplied, with `u_time` (the presentation time wrapped by `shaderTime`),
// `u_motion` (0 under Reduce Motion, so the dashes, the sparkle and the dust stand still) and `u_won`
// (`CrystalQuarryShaders.wonLight(won:limit:)`: 1 on a won level, the Reduce Flashing cap 0.5 under it, blazing the
// exposed gems and seams); and the tier's glow shells (around the gems, the exposed seams and, after a commit, the
// fractures) with the glow program, additive and last (level-0 two shells, level-1 one, level-2 none), with the tier's
// gain as `u_glowGain` and `u_glowLimit` the Reduce Flashing cap (the program applies
// `CrystalQuarryShaders.glowGain(gain:limit:)`). The meshes do not depend on the time, so they are rebuilt only when
// what they read changes: the level, the plan (and so the report), the selected plane, the stage, the failure, the
// actions left, the drawn lift (0.05 while planning, 0.45 · f after a commit, so they are rebuilt while the lifted
// pieces rise), the tier, the aspect or the fallback. Depth and blend state as Erosion Painter's scene (feature 523):
// depth testing off (the window surface carries no depth buffer) and no face culling; the geometry emits its triangles
// in painter's order and a flat quad's cut-out outside its shape has coverage 0 (premultiplied zero), leaving what is
// beneath unchanged. If a program fails to compile or link, the scene falls back to the level-2 board drawn unlit with
// the shared `MeshRenderer` (`CrystalQuarrySceneGeometry.fallback`: ambient 1, the palette colours, the broken marks
// included), keeps the reason and keeps running; nothing here can reach the kernel. A zero-sized drawable is cleared
// and nothing else is drawn. A memory warning (`release()`) drops every GPU object and the meshes; the next frame
// rebuilds them. Modelled on `ErosionPainterBoardScene` (feature 523, as recorded at R02-G23-03).
// Feature 534 (R02-G24-04) T-R02G2404-006 (FR-R02G2404-002, 004, 005, 006, 008, 013): the scene draws with the
// snapshot's view orbit, `snapshot.orbit.camera(aspect:)` (at the authored orbit the fixed camera of R02-G24-03, bit
// for bit), the camera the picker reads, so drawing and picking agree; the meshes also depend on the snapshot's
// presentation state (the dashed ghost fractures and ghost lifts of an accepted preview, the inspection ring and the
// orbit's drawn eye and backdrop, all built by the geometry from the snapshot), so a change of the preview, the
// inspected cell or the orbit rebuilds them. The orbit last drawn is kept for diagnostics. Modelled on
// `ErosionPainterBoardScene` (feature 524, T-R02G2304-006).
// Feature 536 (R02-G24-06) T-R02G2406-005 (FR-R02G2406-004, 007; clarification Q3; research R3 … R5): the presenter's
// eased lights (`CrystalQuarryLights`) are drawn: `u_won` is the won level times
// `CrystalQuarryShaders.wonLight(won: true, limit:)` for both programs (1, or 0.5 under Reduce Flashing, at rest), so
// the blaze of the exposed gems and seams and the won sparkle fade in; the glow gain is multiplied by the glow level;
// and each glow shell's factor is its eased level (vertex data of the glow mesh, built by
// `CrystalQuarrySceneGeometry.glow(_:tier:shells:)`; only the glow mesh is rebuilt, at most once per drawn frame, when
// a level crosses a 1/32 step, the set of shells changes or the lights come to rest). `u_motion` is 0 under Reduce
// Motion or Reduce Flashing, so the dashes, the sparkle and the dust hold their time-zero places. Without lights the
// snapshot's levels are drawn at once (today's look, bit for bit). The unlit fallback is unchanged: it draws no blaze
// and no glow. A tier change or a memory warning resets none of the presenter's levels. Modelled on
// `ErosionPainterBoardScene` (feature 526, T-R02G2306-005).
#if os(iOS)
import CrystalQuarryCore
import Foundation
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// The GL scene of Crystal Quarry.
@MainActor
final class CrystalQuarryBoardScene {
    /// Why the scene draws the fallback; nil while the shader programs work.
    private(set) var fallbackReason: String?
    /// The board fragment source (the tests' seam replaces it with a broken one before setup).
    var boardFragment: String = CrystalQuarryShaders.boardFragment
    /// Whether the dashes, the sparkle and the dust stand still (Reduce Motion): `u_motion` 0.
    var reducedMotion: Bool = false
    /// Whether the glow gain and the blaze are capped (Reduce Flashing); since feature 536 the dashes, the sparkle and
    /// the dust stand still too.
    var reducedFlash: Bool = false
    /// How many times the board mesh was built (tests: it is not rebuilt while nothing it reads changes).
    private(set) var boardBuilds: Int = 0
    /// How many times the glow mesh was built (tests).
    private(set) var glowBuilds: Int = 0
    /// The `u_time` value of the last frame drawn by the shader path (tests; it still advances under Reduce Motion or
    /// Reduce Flashing, where `u_motion` 0 keeps everything still).
    private(set) var lastShaderTime: Double = 0
    /// The `u_won` value of the last frame drawn by the shader path (tests).
    private(set) var lastWonLight: Double = 0
    /// The view orbit of the last frame drawn (feature 534; diagnostics and tests).
    private(set) var orbit: CrystalQuarryViewOrbit = .authored
    /// The glow gain of the last frame drawn by the shader path, the glow level included (feature 536; tests); 0 at a
    /// tier without glow shells.
    private(set) var lastGlowGain: Double = 0
    /// The eased light levels the presenter steps every frame (feature 536): `u_won` is `lights.won` times
    /// `wonLight(won: true, limit:)`, the glow gain is multiplied by `lights.glow` and each glow shell's factor is its
    /// level in `lights.shells` (the glow mesh rebuilt when a level crosses a 1/32 step). Nil draws the snapshot's
    /// levels at once (the renderer tests' default).
    var lights: CrystalQuarryLights?
    /// The shell steps the glow mesh was last built with (feature 536); nil without lights.
    private var glowKey: GlowKey?
    /// The steps of a shell level (feature 536).
    static let shellStepsPerUnit: Double = 32

    /// What the glow mesh's shell factors depend on (feature 536): every shell's level in 1/32 steps and whether the
    /// lights rest (a settled build carries the exact levels).
    private struct GlowKey: Equatable {
        /// Each shell's level in steps of 1/32 (a non-finite level reads 0).
        let steps: [CrystalQuarryShellKey: Int]
        /// Whether the lights rest at their targets.
        let settled: Bool
    }

    /// The glow limit passed normally (no cap below the glow program's highest gain).
    static let standardGlowLimit: Double = CrystalQuarryShaders.maxGlowGain
    /// The Reduce Flashing cap on the glow gain and the blaze (the shared limit 0.5 of the round-two games).
    static let glowGainCap: Double = 0.5
    /// The glow gain base added to ``glowGainPerShell`` times the shells at a tier with glow shells.
    static let glowGainBase: Double = 0.5
    /// The glow gain per glow shell (level-0: 2 shells, level-1: 1).
    static let glowGainPerShell: Double = 0.5

    /// The glow gain passed as `u_glowGain` at `tier`: ``glowGainBase`` + ``glowGainPerShell`` times its glow shells,
    /// capped at the glow program's highest gain, or 0 without glow shells (level-2): level-0 1.5, level-1 1.0,
    /// level-2 0.
    static func glowGain(for tier: CrystalQuarryTier) -> Double {
        guard tier.glowShells > 0 else { return 0 }
        return min(glowGainBase + glowGainPerShell * Double(tier.glowShells), CrystalQuarryShaders.maxGlowGain)
    }

    /// The gain the glow program applies at `tier`: `CrystalQuarryShaders.glowGain(gain:limit:)` of the tier's gain
    /// and the glow limit (Reduce Flashing: at most ``glowGainCap``).
    static func appliedGlowGain(for tier: CrystalQuarryTier, reduceFlashing: Bool) -> Double {
        CrystalQuarryShaders.glowGain(gain: glowGain(for: tier), limit: glowLimit(reduceFlashing: reduceFlashing))
    }

    /// The glow limit passed as `u_glowLimit`: ``standardGlowLimit``, or ``glowGainCap`` under Reduce Flashing.
    static func glowLimit(reduceFlashing: Bool) -> Double {
        reduceFlashing ? glowGainCap : standardGlowLimit
    }

    /// The value passed as `u_motion`: 0 under Reduce Motion (the scene passes Reduce Motion or Reduce Flashing since
    /// feature 536), else 1.
    static func motion(reduceMotion: Bool) -> Double { reduceMotion ? 0 : 1 }

    /// The time passed as `u_time`: `time` wrapped into 0 ..< `CrystalQuarryShaders.timeWrap` (non-finite or negative
    /// counts as 0), keeping float precision on long sessions.
    static func shaderTime(_ time: Double) -> Double {
        guard time.isFinite, time > 0 else { return 0 }
        return time.truncatingRemainder(dividingBy: CrystalQuarryShaders.timeWrap)
    }

    /// What the meshes depend on: everything of the snapshot that the geometry reads, the tier and the fallback (the
    /// report follows from the level and the plan); since feature 534 also the preview, the inspected cell and the
    /// orbit.
    private struct GeometryKey: Equatable {
        /// The level number.
        let levelNumber: Int
        /// The plan (splits and lifts).
        let plan: CrystalQuarryPlan
        /// The selected plane.
        let selected: CrystalQuarryPlane
        /// The stage.
        let stage: CrystalQuarryStage
        /// The failure.
        let failure: CrystalQuarryFailure?
        /// The actions left.
        let actionsLeft: Int
        /// The drawn lift of the lifted pieces (`CrystalQuarrySceneGeometry.lift`).
        let lift: Double
        /// The tier index.
        let tier: Int
        /// Whether the fallback is drawn.
        let fallback: Bool
        /// The previewed actions and the kernel's judgement (feature 534: the ghost fractures and lifts).
        let preview: CrystalQuarryPreview?
        /// The inspected cell (feature 534: the inspection ring).
        let inspected: CrystalQuarryCell?
        /// The view orbit (feature 534: the drawn eye and the backdrop facing it).
        let orbit: CrystalQuarryViewOrbit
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
        glowKey = nil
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

    /// The motion passed as `u_motion`: 0 under Reduce Motion or (feature 536) Reduce Flashing, else 1.
    var motion: Double { Self.motion(reduceMotion: reducedMotion || reducedFlash) }

    /// Draws `snapshot` at `tier` into `context`'s framebuffer through the camera of the snapshot's orbit.
    func render(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier, context: RenderContext,
                frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let low: Vec4 = CrystalQuarryPalette.quarryLow
        let clear = ClearColorScene(red: Float(low.x), green: Float(low.y), blue: Float(low.z))
        try clear.render(context, frame: frame)
        guard context.pixelWidth > 0, context.pixelHeight > 0 else { return }
        aspect = Double(context.pixelWidth) / Double(context.pixelHeight)
        // The snapshot's orbit (feature 534): the camera the picker reads; the authored orbit is R02-G24-03's camera.
        orbit = snapshot.orbit
        let camera: CrystalQuarryCamera = snapshot.orbit.camera(aspect: aspect)
        let next: GeometryKey = key(snapshot, tier: tier)
        if next != geometryKey {
            try rebuild(snapshot, tier: tier)
        } else if fallbackReason == nil, tier.glowShells > 0, currentGlowKey() != glowKey {
            // Feature 536: a shell level crossed a 1/32 step (or the lights came to rest); only the glow mesh.
            try rebuildGlow(snapshot, tier: tier)
        }
        geometryKey = key(snapshot, tier: tier)
        if fallbackReason != nil {
            try drawFallback(camera)
            return
        }
        let won: Double = wonLight(snapshot)
        lastWonLight = won
        let time: Double = Self.shaderTime(snapshot.time)
        lastShaderTime = time
        try drawBoard(camera, time: time, won: Float(won))
        // The glow gain is 0 without glow shells (level-2), where the glow mesh is also empty. Feature 536 eases the
        // glow gain by the glow level.
        let gain: Double = Self.glowGain(for: tier) * glowLevel
        lastGlowGain = gain
        guard gain > 0 else { return }
        try drawGlow(camera, gain: gain, won: Float(won))
    }

    /// The geometry key of `s` at `tier`.
    private func key(_ s: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) -> GeometryKey {
        GeometryKey(levelNumber: s.levelNumber, plan: s.plan, selected: s.selected, stage: s.stage,
                    failure: s.failure, actionsLeft: s.actionsLeft, lift: CrystalQuarrySceneGeometry.lift(s),
                    tier: tier.index, fallback: fallbackReason != nil, preview: s.preview, inspected: s.inspected,
                    orbit: s.orbit)
    }

    /// The `u_won` drawn (feature 536): the eased won level (clamped to 0 … 1, a non-finite level reads 0) times
    /// `CrystalQuarryShaders.wonLight(won: true, limit:)`; without lights `wonLight(won: snapshot.isWon, limit:)`.
    private func wonLight(_ snapshot: CrystalQuarrySceneSnapshot) -> Double {
        guard let level = lights?.won else {
            return CrystalQuarryShaders.wonLight(won: snapshot.isWon, limit: glowLimit)
        }
        let clamped: Double = level.isFinite ? min(max(level, 0), 1) : 0
        return clamped * CrystalQuarryShaders.wonLight(won: true, limit: glowLimit)
    }

    /// The glow level multiplied into the glow gain (feature 536): the eased `lights.glow` clamped to 0 … 1 (a
    /// non-finite level reads 0), or 1 without lights.
    private var glowLevel: Double {
        guard let level = lights?.glow else { return 1 }
        return level.isFinite ? min(max(level, 0), 1) : 0
    }

    /// The glow key of the current lights (feature 536): each shell's level in 1/32 steps and whether they rest; nil
    /// without lights.
    private func currentGlowKey() -> GlowKey? {
        guard let lights else { return nil }
        var steps: [CrystalQuarryShellKey: Int] = [:]
        for (shell, level) in lights.shells {
            let clamped: Double = level.isFinite ? min(max(level, 0), 1) : 0
            steps[shell] = Int((clamped * Self.shellStepsPerUnit).rounded(.down))
        }
        return GlowKey(steps: steps, settled: lights.isSettled)
    }

    /// Rebuilds only the glow mesh for the current shell levels (feature 536: a level crossed a 1/32 step, the set of
    /// shells changed or the lights came to rest while nothing else the meshes read changed). A failing glow program
    /// falls back like ``rebuild(_:tier:)``.
    private func rebuildGlow(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) throws {
        guard let registry else { return }
        glowRenderer?.release()
        glowRenderer = nil
        glowKey = currentGlowKey()
        do {
            let glow: Mesh = CrystalQuarrySceneGeometry.glow(snapshot, tier: tier, shells: lights?.shells)
            glowBuilds += 1
            if !glow.indices.isEmpty {
                glowRenderer = try Self.renderer(glow, vertex: CrystalQuarryShaders.glowVertex,
                                                 fragment: CrystalQuarryShaders.glowFragment,
                                                 name: "crystal-quarry-glow", registry: registry)
            }
        } catch {
            release()
            fallbackReason = "crystal-quarry shader: \(error)"
            try rebuild(snapshot, tier: tier)
        }
    }

    /// Rebuilds the GPU objects for `snapshot` at `tier`: the two programs, or the unlit fallback.
    private func rebuild(_ snapshot: CrystalQuarrySceneSnapshot, tier: CrystalQuarryTier) throws {
        guard let registry else { return }
        let keepFallback: String? = fallbackReason
        release()
        fallbackReason = keepFallback
        if fallbackReason == nil {
            do {
                let board: Mesh = CrystalQuarrySceneGeometry.board(snapshot, tier: tier)
                boardRenderer = try Self.renderer(board, vertex: CrystalQuarryShaders.boardVertex,
                                                  fragment: boardFragment, name: "crystal-quarry-board",
                                                  registry: registry)
                boardBuilds += 1
                // Feature 536: each shell's factor is its eased level (nil lights: today's factors).
                glowKey = currentGlowKey()
                let glow: Mesh = CrystalQuarrySceneGeometry.glow(snapshot, tier: tier, shells: lights?.shells)
                glowBuilds += 1
                if !glow.indices.isEmpty {
                    glowRenderer = try Self.renderer(glow, vertex: CrystalQuarryShaders.glowVertex,
                                                     fragment: CrystalQuarryShaders.glowFragment,
                                                     name: "crystal-quarry-glow", registry: registry)
                }
                return
            } catch {
                release()
                fallbackReason = "crystal-quarry shader: \(error)"
            }
        }
        // Fallback: the level-2 board, unlit, with its palette colours (the broken marks included; level-2 has no
        // glow, sparkle or dust).
        let part: CrystalQuarryColouredMesh = CrystalQuarrySceneGeometry.fallback(snapshot)
        if !part.mesh.indices.isEmpty {
            var mesh: Mesh = part.mesh
            // The normal slot carries shader data (quad-local coordinates, line sides, plane offsets); lighting is off
            // (ambient 1), so every vertex gets a real normal and the fallback reads the colour stream.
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
    private func drawBoard(_ camera: CrystalQuarryCamera, time: Double, won: Float) throws {
        guard let boardRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let motion: Float = Float(motion)
        try boardRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(CrystalQuarryShaders.mvpUniform, matrix4: mvp)
            p.set(CrystalQuarryShaders.timeUniform, Float(time))
            p.set(CrystalQuarryShaders.motionUniform, motion)
            p.set(CrystalQuarryShaders.wonUniform, won)
        }
    }

    /// Draws the glow additively: `u_mvp`, `u_glowGain`, `u_glowLimit` and `u_won`.
    private func drawGlow(_ camera: CrystalQuarryCamera, gain: Double, won: Float) throws {
        guard let glowRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let limit: Float = Float(glowLimit)
        try glowRenderer.draw(blend: .additive, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(CrystalQuarryShaders.mvpUniform, matrix4: mvp)
            p.set(CrystalQuarryShaders.glowGainUniform, Float(gain))
            p.set(CrystalQuarryShaders.glowLimitUniform, limit)
            p.set(CrystalQuarryShaders.wonUniform, won)
        }
    }

    /// Draws the unlit fallback.
    private func drawFallback(_ camera: CrystalQuarryCamera) throws {
        for renderer in fallbackRenderers {
            try renderer.draw(model: .identity, view: .identity, projection: camera.viewProjection,
                              color: Vec4(1, 1, 1, 1), fog: nil)
        }
    }
}
#endif
