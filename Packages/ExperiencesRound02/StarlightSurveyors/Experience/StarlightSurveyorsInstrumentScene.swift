// StarlightSurveyorsInstrumentScene — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-001 ... 004, 007,
// 010; clarifications Q1–Q3; research R4, R8). Draws one `StarlightSurveyorsSceneSnapshot` at one tier through the real
// GL path in three draw calls (two at level-2): the ink-low clear; the instrument mesh
// (`StarlightSurveyorsSceneGeometry.instrument`: the backdrop, the gimbal rings outer, middle and inner with their
// teeth, ticks and pivots, the bezel, the plate and its rim, the lens rings, the constellation lines, the ray tubes,
// the gap lines and failure marks, the gauge plate, the zoom dial, the pips and the actions bars, in the geometry's
// painter's order) with `StarlightSurveyorsShaders.instrument*`, premultiplied, with `u_time` (the presentation time
// wrapped by `shaderTime`), `u_motion` (0 under Reduce Motion, so the ray pulse stands still), `u_won` (1 on a won
// level, the Reduce Flashing cap 0.5 under it) and `u_crystal` (the snapshot's crystal fraction f); the sprite mesh
// (`StarlightSurveyorsSceneGeometry.sprites`: stardust, sky anchors, ghost markers, plain, bright and designated stars,
// edge and tray markers and sparkle as camera-facing quads cut by signed distance) with
// `StarlightSurveyorsShaders.sprite*`, premultiplied, with `u_time`, `u_motion` and `u_detail` (1 where the tier draws
// star detail: falloff, rays and twinkle; 0 at level-2, flat shapes); and the tier's glow shells
// (`StarlightSurveyorsSceneGeometry.glow`: around designated stars, held lenses, ray tubes and won constellations)
// with the glow program, additive and last (level-0 two shells, level-1 one, level-2 none), with the tier's gain as
// `u_glowGain`, the Reduce Flashing cap as `u_glowLimit`, `u_won` and `u_crystal`. The meshes do not depend on the
// time, so they are rebuilt only when what they read changes: the level, the pose, the locks (and so the report), the
// stage, the failure, the actions left, the crystal fraction (while it moves, 0.5 s after a won commit), the tier, the
// aspect or the fallback. Depth testing is off (the window surface carries no depth buffer) and no face is culled; the
// geometry emits its triangles in painter's order and a sprite's cut-out outside its shape has coverage 0
// (premultiplied zero), leaving what is beneath unchanged. If any of the three programs fails to compile or link, the
// scene falls back to the level-2 geometry drawn unlit with the shared `MeshRenderer`
// (`StarlightSurveyorsSceneGeometry.fallback`: ambient 1, the palette colours, the broken marks included), keeps the
// reason and keeps running; nothing here can reach the kernel. A zero-sized drawable is cleared and nothing else is
// drawn. A memory warning (`release()`) drops every GPU object and the meshes; the next frame rebuilds them.
// Modelled on `CrystalQuarryBoardScene` (feature 533, as recorded at R02-G24-03).
//
// Feature 544 (R02-G25-04) T-R02G2504-006 (agent C; FR-R02G2504-002, 005, 006, 008, 013; research R16, R17): the scene
// draws with the snapshot's view orbit, `snapshot.orbit.camera(aspect:)` (at the authored orbit the fixed camera of
// R02-G25-03, bit for bit), the camera the picker reads, so drawing and picking agree; the sprites face that camera.
// The meshes also depend on the snapshot's presentation state (the preview's ghost ring and hollow previewed stars,
// the grabbed ring's outline, the inspected target's outline and the orbit's drawn eye and backdrop, all built by the
// geometry from the snapshot), so a change of the preview, the grabbed ring, the inspection or the orbit rebuilds
// them. The orbit last drawn is kept for diagnostics. Modelled on `CrystalQuarryBoardScene` (feature 534).
#if os(iOS)
import Foundation
import StarlightSurveyorsCore
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// The GL scene of Starlight Surveyors.
@MainActor
final class StarlightSurveyorsInstrumentScene {
    /// The uniform names the three programs read (plan: instrument `u_mvp`, `u_time`, `u_motion`, `u_won`,
    /// `u_crystal`; sprites `u_mvp`, `u_time`, `u_motion`, `u_detail`; glow `u_mvp`, `u_glowGain`, `u_glowLimit`,
    /// `u_won`, `u_crystal`). A uniform a program does not declare is warned once and not applied by `ShaderProgram`.
    enum Uniform {
        /// The view-projection matrix.
        static let mvp: String = "u_mvp"
        /// The wrapped presentation time.
        static let time: String = "u_time"
        /// 1 with full motion, 0 under Reduce Motion.
        static let motion: String = "u_motion"
        /// The won light (1, or the Reduce Flashing cap, on a won level; 0 otherwise).
        static let won: String = "u_won"
        /// The crystal fraction f.
        static let crystal: String = "u_crystal"
        /// 1 where the tier draws star detail, 0 at level-2.
        static let detail: String = "u_detail"
        /// The tier's glow gain.
        static let glowGain: String = "u_glowGain"
        /// The glow limit (the Reduce Flashing cap).
        static let glowLimit: String = "u_glowLimit"
    }

    /// Why the scene draws the fallback; nil while the shader programs work.
    private(set) var fallbackReason: String?
    /// The instrument fragment source (the tests' seam replaces it with a broken one before setup).
    var instrumentFragment: String = StarlightSurveyorsShaders.instrumentFragment
    /// Whether the twinkle, the sparkle, the stardust and the ray pulse stand still (Reduce Motion): `u_motion` 0.
    var reducedMotion: Bool = false
    /// Whether the glow gain and the blaze are capped (Reduce Flashing).
    var reducedFlash: Bool = false
    /// How many times the instrument mesh was built (tests: it is not rebuilt while nothing it reads changes).
    private(set) var instrumentBuilds: Int = 0
    /// How many times the sprite mesh was built (tests).
    private(set) var spriteBuilds: Int = 0
    /// How many times the glow mesh was built (tests).
    private(set) var glowBuilds: Int = 0
    /// The `u_time` value of the last frame drawn by the shader path (tests; it still advances under Reduce Motion,
    /// where `u_motion` 0 keeps everything still).
    private(set) var lastShaderTime: Double = 0
    /// The `u_won` value of the last frame drawn by the shader path (tests).
    private(set) var lastWonLight: Double = 0
    /// The `u_crystal` value of the last frame drawn by the shader path (tests).
    private(set) var lastCrystal: Double = 0
    /// The draw calls of the last frame drawn by the shader path (tests: 3, 3 and 2 by tier).
    private(set) var lastDrawCalls: Int = 0
    /// The view orbit of the last frame drawn (feature 544; diagnostics and tests).
    private(set) var orbit: StarlightSurveyorsViewOrbit = .authored

    /// The highest glow gain any tier passes (level-0).
    static let maxGlowGain: Double = 1.5
    /// The glow limit passed normally (no cap below the highest gain).
    static let standardGlowLimit: Double = maxGlowGain
    /// The Reduce Flashing cap on the glow gain and the blaze (the shared limit 0.5 of the round-two games).
    static let glowGainCap: Double = 0.5
    /// The glow gain base added to ``glowGainPerShell`` times the shells at a tier with glow shells.
    static let glowGainBase: Double = 0.5
    /// The glow gain per glow shell (level-0: 2 shells, level-1: 1).
    static let glowGainPerShell: Double = 0.5
    /// The period (seconds) `u_time` wraps at, keeping float precision on long sessions.
    static let timeWrap: Double = 600

    /// The glow gain passed as `u_glowGain` at `tier`: ``glowGainBase`` + ``glowGainPerShell`` times its glow shells,
    /// capped at ``maxGlowGain``, or 0 without glow shells (level-2): level-0 1.5, level-1 1.0, level-2 0.
    static func glowGain(for tier: StarlightSurveyorsTier) -> Double {
        guard tier.glowShells > 0 else { return 0 }
        return min(glowGainBase + glowGainPerShell * Double(tier.glowShells), maxGlowGain)
    }

    /// The gain the glow program applies at `tier`: the tier's gain capped by the glow limit (Reduce Flashing: at most
    /// ``glowGainCap``), both clamped to 0 ... ``maxGlowGain``.
    static func appliedGlowGain(for tier: StarlightSurveyorsTier, reduceFlashing: Bool) -> Double {
        let gain: Double = min(max(glowGain(for: tier), 0), maxGlowGain)
        let limit: Double = min(max(glowLimit(reduceFlashing: reduceFlashing), 0), maxGlowGain)
        return min(gain, limit)
    }

    /// The glow limit passed as `u_glowLimit`: ``standardGlowLimit``, or ``glowGainCap`` under Reduce Flashing.
    static func glowLimit(reduceFlashing: Bool) -> Double {
        reduceFlashing ? glowGainCap : standardGlowLimit
    }

    /// The won light passed as `u_won`: 0 unless `won`, else 1 capped by `limit` (Reduce Flashing: 0.5).
    static func wonLight(won: Bool, limit: Double) -> Double {
        guard won else { return 0 }
        return min(1, max(0, limit))
    }

    /// The value passed as `u_motion`: 0 under Reduce Motion, else 1.
    static func motion(reduceMotion: Bool) -> Double { reduceMotion ? 0 : 1 }

    /// The value passed as `u_detail`: 1 where `tier` draws star detail (falloff, rays and twinkle), else 0.
    static func detail(_ tier: StarlightSurveyorsTier) -> Double { tier.starDetail ? 1 : 0 }

    /// The time passed as `u_time`: `time` wrapped into 0 ..< ``timeWrap`` (non-finite or negative counts as 0).
    static func shaderTime(_ time: Double) -> Double {
        guard time.isFinite, time > 0 else { return 0 }
        return time.truncatingRemainder(dividingBy: timeWrap)
    }

    /// What the meshes depend on: everything of the snapshot that the geometry reads, the tier and the fallback (the
    /// report and the sky follow from the level, the pose and the locks); since feature 544 also the preview, the
    /// grabbed ring, the inspected target and the orbit.
    private struct GeometryKey: Equatable {
        /// The level number.
        let levelNumber: Int
        /// The pose.
        let pose: StarlightSurveyorsPose
        /// The locked poses.
        let locks: [StarlightSurveyorsPose]
        /// The stage.
        let stage: StarlightSurveyorsStage
        /// The failure.
        let failure: StarlightSurveyorsFailure?
        /// The actions left.
        let actionsLeft: Int
        /// The crystal fraction f.
        let crystal: Double
        /// The tier index.
        let tier: Int
        /// Whether the fallback is drawn.
        let fallback: Bool
        /// The previewed steps and the kernel's judgement (feature 544: the ghost ring and the hollow stars).
        let preview: StarlightSurveyorsPreview?
        /// The grabbed ring (feature 544: its outline).
        let grabbed: StarlightSurveyorsAxis?
        /// The inspected target (feature 544: its outline).
        let inspected: StarlightSurveyorsInspection?
        /// The view orbit (feature 544: the drawn eye, the sprite basis and the backdrop facing it).
        let orbit: StarlightSurveyorsViewOrbit
    }

    /// The registry the GPU objects are made in.
    private var registry: ResourceRegistry?
    /// The instrument program's renderer.
    private var instrumentRenderer: ShaderMeshRenderer?
    /// The sprite program's renderer (nil while the sprite mesh is empty).
    private var spriteRenderer: ShaderMeshRenderer?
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

    /// Records the new aspect; the camera follows on the next draw. The sprites face the drawn camera of the
    /// snapshot's orbit, so the meshes are rebuilt only when the aspect really changed (or the orbit, see the geometry
    /// key).
    func resize(_ context: RenderContext) {
        let next: Double = Double(max(1, context.pixelWidth)) / Double(max(1, context.pixelHeight))
        if next != aspect { geometryKey = nil }
        aspect = next
    }

    /// Releases every GPU object; the next draw rebuilds them (memory warning, teardown).
    func release() {
        instrumentRenderer?.release()
        spriteRenderer?.release()
        glowRenderer?.release()
        for renderer in fallbackRenderers { renderer.release() }
        instrumentRenderer = nil
        spriteRenderer = nil
        glowRenderer = nil
        fallbackRenderers = []
        geometryKey = nil
    }

    /// The number of GPU objects the scene holds: 0 after ``release()`` and positive after a frame was drawn.
    var liveObjectCount: Int {
        var count: Int = fallbackRenderers.count
        if instrumentRenderer != nil { count += 1 }
        if spriteRenderer != nil { count += 1 }
        if glowRenderer != nil { count += 1 }
        return count
    }

    /// The glow limit passed as `u_glowLimit`.
    var glowLimit: Double { Self.glowLimit(reduceFlashing: reducedFlash) }

    /// The motion passed as `u_motion`: 0 under Reduce Motion, else 1.
    var motion: Double { Self.motion(reduceMotion: reducedMotion) }

    /// Draws `snapshot` at `tier` into `context`'s framebuffer through the camera of the snapshot's orbit.
    func render(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier, context: RenderContext,
                frame: FrameInfo) throws {
        GLState.resetForVisualCore(framebuffer: context.framebuffer, width: context.pixelWidth,
                                   height: context.pixelHeight)
        let low: Vec4 = StarlightSurveyorsPalette.inkLow
        let clear = ClearColorScene(red: Float(low.x), green: Float(low.y), blue: Float(low.z))
        try clear.render(context, frame: frame)
        guard context.pixelWidth > 0, context.pixelHeight > 0 else { return }
        aspect = Double(context.pixelWidth) / Double(context.pixelHeight)
        // The snapshot's orbit (feature 544): the camera the picker reads; the authored orbit is R02-G25-03's camera.
        orbit = snapshot.orbit
        let camera: StarlightSurveyorsViewCamera = snapshot.orbit.camera(aspect: aspect)
        let next: GeometryKey = key(snapshot, tier: tier)
        if next != geometryKey { try rebuild(snapshot, tier: tier, camera: camera) }
        geometryKey = key(snapshot, tier: tier)
        if fallbackReason != nil {
            try drawFallback(camera)
            return
        }
        let won: Double = Self.wonLight(won: snapshot.isWon, limit: glowLimit)
        lastWonLight = won
        let crystal: Double = snapshot.crystalFraction.isFinite ? min(max(snapshot.crystalFraction, 0), 1) : 0
        lastCrystal = crystal
        let time: Double = Self.shaderTime(snapshot.time)
        lastShaderTime = time
        var calls: Int = 0
        if try drawInstrument(camera, time: time, won: Float(won), crystal: Float(crystal)) { calls += 1 }
        if try drawSprites(camera, time: time, detail: Float(Self.detail(tier))) { calls += 1 }
        // The glow gain is 0 without glow shells (level-2), where the glow mesh is also empty.
        let gain: Double = Self.glowGain(for: tier)
        if gain > 0, try drawGlow(camera, gain: gain, won: Float(won), crystal: Float(crystal)) { calls += 1 }
        lastDrawCalls = calls
    }

    /// The geometry key of `s` at `tier`.
    private func key(_ s: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier) -> GeometryKey {
        GeometryKey(levelNumber: s.levelNumber, pose: s.pose, locks: s.locks, stage: s.stage, failure: s.failure,
                    actionsLeft: s.actionsLeft, crystal: s.crystalFraction, tier: tier.index,
                    fallback: fallbackReason != nil, preview: s.preview, grabbed: s.grabbed, inspected: s.inspected,
                    orbit: s.orbit)
    }

    /// Rebuilds the GPU objects for `snapshot` at `tier`: the three programs, or the unlit fallback.
    private func rebuild(_ snapshot: StarlightSurveyorsSceneSnapshot, tier: StarlightSurveyorsTier,
                         camera: StarlightSurveyorsViewCamera) throws {
        guard let registry else { return }
        let keepFallback: String? = fallbackReason
        release()
        fallbackReason = keepFallback
        if fallbackReason == nil {
            do {
                let instrument: Mesh = StarlightSurveyorsSceneGeometry.instrument(snapshot, tier: tier)
                instrumentRenderer = try Self.renderer(instrument, vertex: StarlightSurveyorsShaders.instrumentVertex,
                                                       fragment: instrumentFragment,
                                                       name: "starlight-surveyors-instrument", registry: registry)
                instrumentBuilds += 1
                let sprites: Mesh = StarlightSurveyorsSceneGeometry.sprites(snapshot, tier: tier, camera: camera)
                spriteBuilds += 1
                if !sprites.indices.isEmpty {
                    spriteRenderer = try Self.renderer(sprites, vertex: StarlightSurveyorsShaders.spriteVertex,
                                                       fragment: StarlightSurveyorsShaders.spriteFragment,
                                                       name: "starlight-surveyors-sprites", registry: registry)
                }
                let glow: Mesh = StarlightSurveyorsSceneGeometry.glow(snapshot, tier: tier)
                glowBuilds += 1
                if !glow.indices.isEmpty {
                    glowRenderer = try Self.renderer(glow, vertex: StarlightSurveyorsShaders.glowVertex,
                                                     fragment: StarlightSurveyorsShaders.glowFragment,
                                                     name: "starlight-surveyors-glow", registry: registry)
                }
                return
            } catch {
                release()
                fallbackReason = "starlight-surveyors shader: \(error)"
            }
        }
        // Fallback: the level-2 instrument and sprites, unlit, with their palette colours (the broken marks included;
        // level-2 has no glow, sparkle or stardust).
        let part: StarlightSurveyorsColouredMesh = StarlightSurveyorsSceneGeometry.fallback(snapshot)
        if !part.mesh.indices.isEmpty {
            var mesh: Mesh = part.mesh
            // The normal slot may carry shader data; lighting is off (ambient 1), so every vertex gets a real normal
            // and the fallback reads the colour stream.
            mesh.normals = Array(repeating: Vec3(0, 0, 1), count: mesh.positions.count)
            let renderer: MeshRenderer = try MeshRenderer(mesh: mesh, colors: part.colours, registry: registry)
            renderer.ambient = 1
            fallbackRenderers.append(renderer)
        }
        instrumentBuilds += 1
    }

    /// A shader mesh renderer for `mesh` with the named program.
    private static func renderer(_ mesh: Mesh, vertex: String, fragment: String, name: String,
                                 registry: ResourceRegistry) throws -> ShaderMeshRenderer {
        try ShaderMeshRenderer(mesh: mesh, vertex: vertex, fragment: fragment, registry: registry,
                               vertexName: name + ".vert", fragmentName: name + ".frag")
    }

    /// Draws the instrument mesh: `u_mvp`, `u_time`, `u_motion`, `u_won` and `u_crystal`; whether it drew.
    private func drawInstrument(_ camera: StarlightSurveyorsViewCamera, time: Double, won: Float,
                                crystal: Float) throws -> Bool {
        guard let instrumentRenderer else { return false }
        let mvp: [Float] = camera.viewProjection.floats
        let motion: Float = Float(motion)
        try instrumentRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(Uniform.mvp, matrix4: mvp)
            p.set(Uniform.time, Float(time))
            p.set(Uniform.motion, motion)
            p.set(Uniform.won, won)
            p.set(Uniform.crystal, crystal)
        }
        return true
    }

    /// Draws the sprite mesh: `u_mvp`, `u_time`, `u_motion` and `u_detail`; whether it drew.
    private func drawSprites(_ camera: StarlightSurveyorsViewCamera, time: Double, detail: Float) throws -> Bool {
        guard let spriteRenderer else { return false }
        let mvp: [Float] = camera.viewProjection.floats
        let motion: Float = Float(motion)
        try spriteRenderer.draw(blend: .premultipliedAlpha, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(Uniform.mvp, matrix4: mvp)
            p.set(Uniform.time, Float(time))
            p.set(Uniform.motion, motion)
            p.set(Uniform.detail, detail)
        }
        return true
    }

    /// Draws the glow additively: `u_mvp`, `u_glowGain`, `u_glowLimit`, `u_won` and `u_crystal`; whether it drew.
    private func drawGlow(_ camera: StarlightSurveyorsViewCamera, gain: Double, won: Float,
                          crystal: Float) throws -> Bool {
        guard let glowRenderer else { return false }
        let mvp: [Float] = camera.viewProjection.floats
        let limit: Float = Float(glowLimit)
        try glowRenderer.draw(blend: .additive, cullBackFaces: false) { (p: ShaderProgram) in
            p.set(Uniform.mvp, matrix4: mvp)
            p.set(Uniform.glowGain, Float(gain))
            p.set(Uniform.glowLimit, limit)
            p.set(Uniform.won, won)
            p.set(Uniform.crystal, crystal)
        }
        return true
    }

    /// Draws the unlit fallback.
    private func drawFallback(_ camera: StarlightSurveyorsViewCamera) throws {
        for renderer in fallbackRenderers {
            try renderer.draw(model: .identity, view: .identity, projection: camera.viewProjection,
                              color: Vec4(1, 1, 1, 1), fog: nil)
        }
    }
}
#endif
