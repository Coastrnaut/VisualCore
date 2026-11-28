// MyceliumArchitectBoardScene — feature 513 (R02-G22-03) T-R02G2203-005 (FR-R02G2203-001 … 004, 007, 010;
// clarifications Q1–Q4). Draws one `MyceliumArchitectSceneSnapshot` at one tier through the real GL path: the cave
// clear; the board mesh (`MyceliumArchitectSceneGeometry.board`: the backdrop with its spore points, the floor and grid,
// the sites, toxins, rocks, blockers, nutrients, the veins up to the shown pulse, the blooms, the hyphae fuzz, the
// sprouts, the root and terminal caps with their pips, the spores, the weight gauge, the terminal pips and the actions
// bars, in the geometry's painter's order) with `MyceliumArchitectShaders.board*`, premultiplied, with `u_time` (the
// presentation time wrapped by `shaderTime`), `u_motion` (0 under Reduce Motion, so the vein pulses, toxin ripples,
// fuzz and spores stand still) and `u_won` (1 on a won level, brightening the veins and the luminous caps); and the
// tier's glow shells (around the root, the open terminal caps and the shown blooms) with the glow program, additive and
// last (level-0 two shells, level-1 one, level-2 none), the gain capped by `u_glowLimit` (the Reduce Flashing cap).
// The meshes do not depend on the time, so they are rebuilt only when what they read changes: the level, the
// arrangement, the shown pulse, the stage, the failure, the actions left, the tier, the aspect or the fallback. Depth
// and blend state as Binary Gardens' scene (feature 503): depth testing off (the window surface carries no depth
// buffer) and no face culling; the geometry emits its triangles in painter's order (by kind and index; a solid's far
// side first), and a flat quad's cut-out outside its shape has coverage 0 (premultiplied zero), leaving what is beneath
// unchanged. If a program fails, the scene falls back to the level-2 board drawn unlit with the shared `MeshRenderer`
// (`MyceliumArchitectSceneGeometry.fallback`: ambient 1, the palette colours, the broken marks included) and keeps the
// reason; nothing here can reach the kernel. A zero-sized drawable is cleared and nothing else is drawn. Modelled on
// `BinaryGardensSystemScene` (feature 503).
// Feature 514 (R02-G22-04) T-R02G2204-006 (FR-R02G2204-007, 008, 013): the scene draws with the snapshot's view orbit,
// `snapshot.orbit.camera(aspect:)` (at the authored orbit the fixed camera of R02-G22-03, bit for bit), the camera the
// picker reads, so drawing and picking agree; the meshes also depend on the snapshot's presentation state (the ghost
// veins of a preview, the inspection ring and the orbit's drawn eye and backdrop), so a change of the preview, the
// inspected cell or the orbit rebuilds them. The orbit last drawn is kept for diagnostics.
// Feature 516 (R02-G22-06) T-R02G2206-005 (FR-R02G2206-004, 007; clarifications Q2, Q3; research R2 … R5): the
// presenter's eased lights (`MyceliumArchitectLights`) are drawn: the glow gain is multiplied by the glow level, `u_won`
// is the won level, and each glow shell's factor is its eased level (vertex data of the glow mesh, built by
// `MyceliumArchitectSceneGeometry.glow(_:tier:shells:)`; only the glow mesh is rebuilt, at most once per drawn frame,
// when a level crosses a 1/32 step, the set of shells changes or the lights come to rest). `u_motion` is 0 under Reduce
// Motion or Reduce Flashing, so the vein pulses, toxin ripples, fuzz and spores hold their time-zero places and the
// board is still between actions. The unlit fallback has no won uniform, so its won look is drawn in colours: the
// not-won colours are the palette's, the won colours add to the veins a quarter of the emerald and to the luminous caps
// (the root and the open terminals) a quarter of the glow colour, as the board fragment does at `u_won` 1
// (`wonColours(_:)`), and the fallback board blends the two by the won level (`blendedColours(off:on:level:)`), rebuilt
// when that level moves by a tenth or more. Without lights the snapshot's levels are drawn at once (today's look). A
// tier change or a memory warning resets none of the presenter's levels. Modelled on `BinaryGardensSystemScene`
// (feature 506).
#if os(iOS)
import Foundation
import MyceliumArchitectCore
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// The GL scene of Mycelium Architect.
@MainActor
final class MyceliumArchitectBoardScene {
    /// Why the scene draws the fallback; nil while the shader programs work.
    private(set) var fallbackReason: String?
    /// The board fragment source (the tests' seam replaces it with a broken one before setup).
    var boardFragment: String = MyceliumArchitectShaders.boardFragment
    /// Whether the vein pulses, ripples, fuzz and spores stand still (Reduce Motion): `u_motion` 0.
    var reducedMotion: Bool = false
    /// Whether the glow gain is capped (Reduce Flashing); since feature 516 the vein pulses, ripples, fuzz and spores
    /// stand still too.
    var reducedFlash: Bool = false
    /// How many times the board mesh was built (tests: it is not rebuilt while nothing it reads changes).
    private(set) var boardBuilds: Int = 0
    /// How many times the glow mesh was built (tests).
    private(set) var glowBuilds: Int = 0
    /// The `u_time` value of the last frame drawn by the shader path (tests; it still advances under Reduce Motion or
    /// Reduce Flashing, where `u_motion` 0 keeps everything still).
    private(set) var lastShaderTime: Double = 0
    /// The view orbit of the last frame drawn (feature 514; diagnostics and tests).
    private(set) var orbit: MyceliumArchitectViewOrbit = .authored
    /// The eased light levels the presenter steps every frame (feature 516): the glow gain is multiplied by
    /// `lights.glow`, `u_won` is `lights.won`, each glow shell's factor is its level in `lights.shells` (the glow mesh
    /// rebuilt when a level crosses a 1/32 step) and the fallback board's won colours are blended by `lights.won`
    /// (rebuilt when it moves by a tenth or more). Nil draws the snapshot's levels at once (the renderer tests' default).
    var lights: MyceliumArchitectLights?
    /// The shell steps the glow mesh was last built with (feature 516); nil without lights.
    private var glowKey: GlowKey?
    /// The steps of a shell level (feature 516).
    static let shellStepsPerUnit: Double = 32
    /// The board material code of a grown vein (`MyceliumArchitectMaterial.vein`), brightened by the won look.
    static let veinCode: Int = 9
    /// The board material codes of the luminous caps (`root`, `terminalOpen`), brightened by the won look.
    static let luminousCodes: [Int] = [12, 14]
    /// The share of the emerald a won vein adds, and of the glow colour a won luminous cap adds (the board fragment's
    /// 0.25 at `u_won` 1).
    static let wonShare: Double = 0.25

    /// What the glow mesh's shell factors depend on (feature 516): every shell's level in 1/32 steps and whether the
    /// lights rest (a settled build carries the exact levels).
    private struct GlowKey: Equatable {
        /// Each shell's level in steps of 1/32 (a non-finite level reads 0).
        let steps: [MyceliumArchitectShellKey: Int]
        /// Whether the lights rest at their targets.
        let settled: Bool
    }

    /// The glow limit passed normally (no cap below the glow program's highest gain).
    static let standardGlowLimit: Double = MyceliumArchitectShaders.maxGlowGain
    /// The Reduce Flashing cap on the glow gain (the shared limit 0.5 of the round-two games).
    static let glowGainCap: Double = 0.5
    /// The glow gain base added to ``glowGainPerShell`` times the shells at a tier with glow shells.
    static let glowGainBase: Double = 0.5
    /// The glow gain per glow shell (level-0: 2 shells, level-1: 1).
    static let glowGainPerShell: Double = 0.5

    /// The glow gain passed as `u_glowGain` at `tier`: ``glowGainBase`` + ``glowGainPerShell`` times its glow shells,
    /// capped at the glow program's highest gain, or 0 without glow shells (level-2). Level-0 (1.5) > level-1 (1.0) > 0.
    static func glowGain(for tier: MyceliumArchitectTier) -> Double {
        guard tier.glowShells > 0 else { return 0 }
        return min(glowGainBase + glowGainPerShell * Double(tier.glowShells), MyceliumArchitectShaders.maxGlowGain)
    }

    /// The glow limit passed as `u_glowLimit`: ``standardGlowLimit``, or ``glowGainCap`` under Reduce Flashing.
    static func glowLimit(reduceFlashing: Bool) -> Double {
        reduceFlashing ? glowGainCap : standardGlowLimit
    }

    /// The value passed as `u_motion`: 0 under Reduce Motion, else 1.
    static func motion(reduceMotion: Bool) -> Double { reduceMotion ? 0 : 1 }

    /// The time passed as `u_time`: `time` wrapped into 0 ..< `MyceliumArchitectShaders.timeWrap` (non-finite or
    /// negative counts as 0), keeping float precision on long sessions.
    static func shaderTime(_ time: Double) -> Double {
        guard time.isFinite, time > 0 else { return 0 }
        return time.truncatingRemainder(dividingBy: MyceliumArchitectShaders.timeWrap)
    }

    /// What the meshes depend on: everything of the snapshot that the geometry reads, the tier and the fallback.
    private struct GeometryKey: Equatable {
        let levelNumber: Int
        let arrangement: MyceliumArchitectArrangement
        let shownPulse: Int
        let stage: MyceliumArchitectStage
        let failure: MyceliumArchitectFailure?
        let actionsLeft: Int
        let tier: Int
        let fallback: Bool
        /// The previewed change and its verdict (feature 514: the ghost veins).
        let preview: MyceliumArchitectPreview?
        /// The inspected cell (feature 514: the inspection ring).
        let inspectedCell: MyceliumArchitectCell?
        /// The view orbit (feature 514: the drawn eye and the backdrop face it).
        let orbit: MyceliumArchitectViewOrbit
        /// The won level in tenths, in the fallback only (feature 516): the fallback's colours depend on it.
        let wonTenths: Int
    }

    private var registry: ResourceRegistry?
    private var boardRenderer: ShaderMeshRenderer?
    private var glowRenderer: ShaderMeshRenderer?
    private var fallbackRenderers: [MeshRenderer] = []
    private var geometryKey: GeometryKey?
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

    /// The motion passed as `u_motion`: 0 under Reduce Motion or (feature 516) Reduce Flashing, else 1.
    var motion: Double { Self.motion(reduceMotion: reducedMotion || reducedFlash) }

    /// Draws `snapshot` at `tier` into `context`'s framebuffer.
    func render(_ snapshot: MyceliumArchitectSceneSnapshot, tier: MyceliumArchitectTier, context: RenderContext,
                frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let cave: Vec4 = MyceliumArchitectPalette.cave
        let clear = ClearColorScene(red: Float(cave.x), green: Float(cave.y), blue: Float(cave.z))
        try clear.render(context, frame: frame)
        guard context.pixelWidth > 0, context.pixelHeight > 0 else { return }
        aspect = Double(context.pixelWidth) / Double(context.pixelHeight)
        // The snapshot's orbit (feature 514): the camera the picker reads; the authored orbit is R02-G22-03's camera.
        orbit = snapshot.orbit
        let camera: MyceliumArchitectCamera = snapshot.orbit.camera(aspect: aspect)
        let next: GeometryKey = key(snapshot, tier: tier)
        if next != geometryKey {
            try rebuild(snapshot, tier: tier)
        } else if fallbackReason == nil, tier.glowShells > 0, currentGlowKey() != glowKey {
            // Feature 516: a shell level crossed a 1/32 step (or the lights came to rest); only the glow mesh.
            try rebuildGlow(snapshot, tier: tier)
        }
        geometryKey = key(snapshot, tier: tier)
        if fallbackReason != nil {
            try drawFallback(camera)
            return
        }
        let won: Float = Float(wonLevel(snapshot))
        let time: Double = Self.shaderTime(snapshot.time)
        lastShaderTime = time
        try drawBoard(camera, time: time, won: won)
        // The glow gain is 0 without glow shells (level-2), where the glow mesh is also empty. Feature 516 eases the
        // glow gain by the glow level.
        let gain: Double = Self.glowGain(for: tier) * (lights?.glow ?? 1)
        guard gain > 0 else { return }
        try drawGlow(camera, gain: gain, won: won)
    }

    /// The geometry key of `snapshot` at `tier`.
    private func key(_ s: MyceliumArchitectSceneSnapshot, tier: MyceliumArchitectTier) -> GeometryKey {
        GeometryKey(levelNumber: s.levelNumber, arrangement: s.arrangement, shownPulse: s.shownPulse, stage: s.stage,
                    failure: s.failure, actionsLeft: s.actionsLeft, tier: tier.index, fallback: fallbackReason != nil,
                    preview: s.preview, inspectedCell: s.inspectedCell, orbit: s.orbit,
                    wonTenths: fallbackReason != nil ? Int((wonLevel(s) * 10).rounded(.down)) : 0)
    }

    /// The won level drawn (feature 516): the eased `lights.won` clamped to 0 … 1 (a non-finite level reads 0), or 1 on
    /// a won snapshot and 0 otherwise without lights.
    private func wonLevel(_ snapshot: MyceliumArchitectSceneSnapshot) -> Double {
        guard let level = lights?.won else { return snapshot.isWon ? 1 : 0 }
        return level.isFinite ? min(max(level, 0), 1) : 0
    }

    /// The glow key of the current lights (feature 516): each shell's level in 1/32 steps and whether they rest; nil
    /// without lights.
    private func currentGlowKey() -> GlowKey? {
        guard let lights else { return nil }
        var steps: [MyceliumArchitectShellKey: Int] = [:]
        for (shell, level) in lights.shells {
            let clamped: Double = level.isFinite ? min(max(level, 0), 1) : 0
            steps[shell] = Int((clamped * Self.shellStepsPerUnit).rounded(.down))
        }
        return GlowKey(steps: steps, settled: lights.isSettled)
    }

    /// The won colours of a fallback part (feature 516): each vertex of a grown vein (code 9) adds ``wonShare`` of the
    /// emerald and each vertex of a luminous cap (the root 12, an open terminal 14) ``wonShare`` of the glow colour,
    /// clamped to 1, as the board fragment brightens them at `u_won` 1; a broken mark and every other material keep
    /// their colour. The material is read from the vertex's a_uv.x as the shader decodes it (code = ⌊x + 0.001⌋,
    /// broken when the remainder is at least 0.375). A part whose uv and colour counts differ is returned unchanged.
    /// Pure.
    static func wonColours(_ part: MyceliumArchitectColouredMesh) -> [Vec4] {
        let uvs: [Vec2] = part.mesh.uvs
        guard uvs.count == part.colours.count else { return part.colours }
        let emerald: Vec4 = MyceliumArchitectPalette.emerald
        let glow: Vec4 = MyceliumArchitectPalette.glow
        var result: [Vec4] = []
        result.reserveCapacity(part.colours.count)
        for index in part.colours.indices {
            let colour: Vec4 = part.colours[index]
            let x: Double = Double(uvs[index].x)
            let safe: Double = x.isFinite ? max(x, 0) : 0
            let whole: Double = (safe + 0.001).rounded(.down)
            let broken: Bool = safe - whole >= 0.375
            let code: Int = Int(whole)
            var add: Vec4?
            if !broken && code == Self.veinCode { add = emerald }
            if !broken && Self.luminousCodes.contains(code) { add = glow }
            guard let add else {
                result.append(colour)
                continue
            }
            let share: Double = Self.wonShare
            result.append(Vec4(min(Double(colour.x) + share * Double(add.x), 1),
                               min(Double(colour.y) + share * Double(add.y), 1),
                               min(Double(colour.z) + share * Double(add.z), 1), Double(colour.w)))
        }
        return result
    }

    /// The colours of the fallback board at won level `level` (feature 516): each colour of `off` (the not-won
    /// colours) moved toward the same vertex's colour of `on` (the won colours) by `level`, clamped to 0 … 1 (a
    /// non-finite level reads 0). Lists of different lengths cannot be blended vertex by vertex: then `on` from a level
    /// of 0.5 up, `off` below. Pure.
    static func blendedColours(off: [Vec4], on: [Vec4], level: Double) -> [Vec4] {
        let t: Double = level.isFinite ? min(max(level, 0), 1) : 0
        guard off.count == on.count else { return t >= 0.5 ? on : off }
        var result: [Vec4] = []
        result.reserveCapacity(off.count)
        for index in off.indices {
            let a: Vec4 = off[index]
            let b: Vec4 = on[index]
            result.append(Vec4(Double(a.x) + (Double(b.x) - Double(a.x)) * t,
                               Double(a.y) + (Double(b.y) - Double(a.y)) * t,
                               Double(a.z) + (Double(b.z) - Double(a.z)) * t,
                               Double(a.w) + (Double(b.w) - Double(a.w)) * t))
        }
        return result
    }

    /// Rebuilds only the glow mesh for the current shell levels (feature 516: a level crossed a 1/32 step, the set of
    /// shells changed or the lights came to rest while nothing else the meshes read changed). A failing glow program
    /// falls back like ``rebuild(_:tier:)``.
    private func rebuildGlow(_ snapshot: MyceliumArchitectSceneSnapshot, tier: MyceliumArchitectTier) throws {
        guard let registry else { return }
        glowRenderer?.release()
        glowRenderer = nil
        glowKey = currentGlowKey()
        do {
            let glow: Mesh = MyceliumArchitectSceneGeometry.glow(snapshot, tier: tier, shells: lights?.shells)
            glowBuilds += 1
            if !glow.indices.isEmpty {
                glowRenderer = try Self.renderer(glow, vertex: MyceliumArchitectShaders.glowVertex,
                                                 fragment: MyceliumArchitectShaders.glowFragment,
                                                 name: "mycelium-architect-glow", registry: registry)
            }
        } catch {
            release()
            fallbackReason = "mycelium-architect shader: \(error)"
            try rebuild(snapshot, tier: tier)
        }
    }

    /// Rebuilds the GPU objects for `snapshot` at `tier`: the two programs, or the unlit fallback.
    private func rebuild(_ snapshot: MyceliumArchitectSceneSnapshot, tier: MyceliumArchitectTier) throws {
        guard let registry else { return }
        let keepFallback: String? = fallbackReason
        release()
        fallbackReason = keepFallback
        if fallbackReason == nil {
            do {
                let board: Mesh = MyceliumArchitectSceneGeometry.board(snapshot, tier: tier)
                boardRenderer = try Self.renderer(board, vertex: MyceliumArchitectShaders.boardVertex,
                                                  fragment: boardFragment, name: "mycelium-architect-board",
                                                  registry: registry)
                boardBuilds += 1
                // Feature 516: each shell's factor is its eased level (nil lights: today's factors).
                glowKey = currentGlowKey()
                let glow: Mesh = MyceliumArchitectSceneGeometry.glow(snapshot, tier: tier, shells: lights?.shells)
                glowBuilds += 1
                if !glow.indices.isEmpty {
                    glowRenderer = try Self.renderer(glow, vertex: MyceliumArchitectShaders.glowVertex,
                                                     fragment: MyceliumArchitectShaders.glowFragment,
                                                     name: "mycelium-architect-glow", registry: registry)
                }
                return
            } catch {
                release()
                fallbackReason = "mycelium-architect shader: \(error)"
            }
        }
        // Fallback: the level-2 board, unlit, with its palette colours (the broken marks included; level-2 has no
        // glow, no fuzz and no spores).
        let part: MyceliumArchitectColouredMesh = MyceliumArchitectSceneGeometry.fallback(snapshot)
        if !part.mesh.indices.isEmpty {
            var mesh: Mesh = part.mesh
            // The normal slot carries shader data (quad-local coordinates, plane offsets); lighting is off (ambient 1),
            // so every vertex gets a real normal and the fallback reads the colour stream.
            mesh.normals = Array(repeating: Vec3(0, 0, 1), count: mesh.positions.count)
            // Feature 516: the won look in colours, blended by the won level (0 without lights on a board not won).
            let colours: [Vec4] = Self.blendedColours(off: part.colours, on: Self.wonColours(part),
                                                      level: wonLevel(snapshot))
            let renderer: MeshRenderer = try MeshRenderer(mesh: mesh, colors: colours, registry: registry)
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
    private func drawBoard(_ camera: MyceliumArchitectCamera, time: Double, won: Float) throws {
        guard let boardRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let motion: Float = Float(motion)
        try boardRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(MyceliumArchitectShaders.mvpUniform, matrix4: mvp)
            p.set(MyceliumArchitectShaders.timeUniform, Float(time))
            p.set(MyceliumArchitectShaders.motionUniform, motion)
            p.set(MyceliumArchitectShaders.wonUniform, won)
        }
    }

    /// Draws the glow additively: `u_mvp`, `u_glowGain`, `u_glowLimit` and `u_won`.
    private func drawGlow(_ camera: MyceliumArchitectCamera, gain: Double, won: Float) throws {
        guard let glowRenderer else { return }
        let mvp: [Float] = camera.viewProjection.floats
        let limit: Float = Float(glowLimit)
        try glowRenderer.draw(blend: .additive, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(MyceliumArchitectShaders.mvpUniform, matrix4: mvp)
            p.set(MyceliumArchitectShaders.glowGainUniform, Float(gain))
            p.set(MyceliumArchitectShaders.glowLimitUniform, limit)
            p.set(MyceliumArchitectShaders.wonUniform, won)
        }
    }

    /// Draws the unlit fallback.
    private func drawFallback(_ camera: MyceliumArchitectCamera) throws {
        for renderer in fallbackRenderers {
            try renderer.draw(model: .identity, view: .identity, projection: camera.viewProjection,
                              color: Vec4(1, 1, 1, 1), fog: nil)
        }
    }
}
#endif
