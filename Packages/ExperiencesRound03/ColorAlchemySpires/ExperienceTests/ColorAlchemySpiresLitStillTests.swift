// ColorAlchemySpiresLitStillTests — feature R03-G05-05 T-R03G0505-021, T-R03G0505-024, T-R03G0505-025 (agent F)
// (FR-R03G0505-001 … 011; SC-R03G0505-002, 005, 006, 007, 008; US1, US2, US4, US5; research D4, D5, D8, D9;
// contracts/look.md). Real GL frames of the lit, glowing spires.
//
// Per research D9 a level is measured with two draws on one host at one size: (1) `ColorAlchemySpiresLitDrawing`
// alone (no glow) and (2) `ColorAlchemySpiresLitDrawing.effectScene` with the tier's glow, both at the target stacks
// and beat 0. The masks are the shared `ProjectedCoverage` of the disc-coded parts (`SpireDiscCodes.codedParts`) of
// the compiled snapshot (target stacks, the drawn tier) under `projection(aspect: 1) · view()` of
// `ColorAlchemySpiresSceneCompiler.camera` (rows top down, like `StillImage`). Class masks come from code-split
// sub-meshes (analysis A2): of every plinth, fixed and tray part the triangles whose three vertices share one code
// (`SpireDiscCodes.code(uvx:)` → `SpirePartClass(code:)`: stone, glass or tip); rocks by part; each beam by part (tube,
// emitter and receiver). A class's measured pixels are those covered by that class's layer only (every beam is its own
// layer; glass, stone, tip and rock are one layer each), eroded by 1 px (edge rasterisation); the backdrop is every
// pixel farther than 1 px from every part. Every beam is held at the target stacks (`ColorAlchemySpiresField
// .beamHolds`), checked first.
//   - glowBandAndDarkBackground (T-021; SC-005): cas-001, cas-021, cas-041, cas-061 and cas-081 at tier 0,
//     1,290 × 1,290 px (the phone width): the 4-px band outside the held beams' silhouettes (dilation minus every
//     part) gains ≥ 0.02 mean linear luminance from (1) to (2); the backdrop farther than 16 px from every part stays
//     below 0.05 in (2). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-021; SC-006; research D8, D9): 480 consecutive beats (one period) of cas-081 at tier 0,
//     128 × 128 px; every 8 × 8 region's mean linear luminance (`FlashCounter.regionMeans`) shows at most 3 flashes
//     in any 60-frame window (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-021; SC-006): cas-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain. Prints `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-021; SC-006; FR-005): with Reduce Motion the frames at frame indices 0 and 137 are
//     byte-equal; without it beat 137 changes the frame. Prints `PROBE held-beat`.
//   - tiersKeepTheClassOrder (T-024): cas-081 at tiers 0 … 3 keeps SC-002's class order; tier 3's band changes by
//     < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-024): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program and keep
//     `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched, fallbackDrawsTheLambertScene, shiftedPlinthSetsTheCodeReason,
//     lifecycleRedrawsTheFirstFrame, beamStateChangeRebuildsNoBeam (T-024; SC-007; FR-004, FR-010, FR-011): a beam's
//     held flag, hues and the beat are uniforms, so a stacks change that flips a beam's state rebuilds exactly the
//     parts whose coded mesh changed (the plinth and the tray, never a beam), and an equal stacks or a beat rebuilds
//     nothing.
//   - litStillsShowTheLook (T-025; SC-002, SC-008): the five levels at tier 0, target stacks, beat 0, 512 × 512 px;
//     on the frame before the glow pass the mean luminance falls in the order held beam > glass > stone > rock >
//     backdrop (absent classes skipped and counted), and every held beam segment with at least 30 measured pixels
//     (its tube triangles, segment = `SpireBeamShading.segment` of the triangle's mean uv.y, covered by no other
//     layer) has its hue as the nearest of the 12 `HueWheel.z12` hues to its mean linear colour (by the angle of the
//     chroma vector, which the fit towards grey keeps; research I4); each
//     glowing still prints `PROBE lit-still <id> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS` names a
//     folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>.png.
// Convergence round 1 (R03-G05-05 T-R03G0505-036, CLAUDE.md rule 13): the layer depth, the exclusive (1-px eroded)
// class pixels, the backdrop, the union of the measured beams and the glow-band statistic are the shared
// `ProjectedCoverage` layer helpers of VisualCoreScenes; the PNG probe, the lit-pixel count, the leak-counting destroy
// and the retire-bound expectation are the shared `StillProbe`, `RenderHost.destroyCountingLeaks()` and
// `LitPartDrawing.expectedBuilds` of VisualCoreRendering; the stills folder is `RegressionFixtures.stillsFolder`. Every
// probe value and still hash is unchanged. New in that round:
//   - glass hues (T-038; FR-002), in litStillsShowTheLook: each glass kind k's pixels (the triangles of the disc-coded
//     plinth, fixed and tray meshes whose three vertices carry code k + 1, covered by that kind only and by the glass
//     layer only, eroded by 1 px) read, by the chroma angle of their mean linear colour on the frame before the glow
//     pass, nearest to `SpireShading.glassTint(hue: turns[k], look:)` among the tints of the 12 turns
//     (`SpireBeamUniforms.turns`); kinds with fewer than 30 measured pixels are skipped and counted. Prints
//     `PROBE lit-glass-hues`.
//   - beam ends (T-039; FR-003), in litStillsShowTheLook: each held beam's emitter sphere (triangles with uv.x 0.5 on
//     every vertex of the flagged mesh) reads the source hue and its receiver sphere (uv.x 1) the target hue, as the
//     nearest `HueWheel.z12` colour by chroma angle (`nearestHue`); a sphere's pixels are covered by no other layer and
//     by neither the beam's tube nor its other sphere, eroded by 1 px; spheres with fewer than 20 such pixels are
//     skipped and counted. Prints `PROBE lit-ends`.
//   - startStackDimBeamStaysCapped (T-040; US3, SC-004): the first still level with an unheld beam at its start stacks,
//     tier 0, 512 × 512 px: the mean linear luminance of the dim beams' exclusive pixels on the frame before the glow
//     pass, sRGB-encoded, stays within one 8-bit step of the encoded dim cap (`SpireShading.dimCap`); the 4-px band
//     outside the dim beams (minus every part and every pixel within 16 px of a held beam) gains < 0.005 from the glow.
//     Prints `PROBE lit-dim-beam`.
//   - applyReachesTheDrawingAndTheScene, refusedStacksSetTheSceneReason, cameraOverrideAndReduceFlashingRecord (T-043;
//     contracts/look.md): `ColorAlchemySpiresLitDrawing.apply(_:reduceFlashing:to:)` sets the drawing's look and
//     Reduce Flashing record and the scene's graph, bypass and limiter (a foreign content only gets the glow); stacks
//     the scene compiler refuses set `sceneReason` ("scene: …"), draw the black clear, and later keep the previous
//     picture; the public `camera` override equal to the framing camera draws the same frame, a turned one another,
//     nil returns to the framing; `setReduceFlashing` is recorded and leaves the pixels unchanged.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import Foundation
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

@Suite(.serialized) @MainActor struct ColorAlchemySpiresLitStillTests {
    /// The still edge in pixels (research D9).
    static let size: Int = 512
    /// The edge of the tier, lifecycle and rebuild frames in pixels (short runs; nothing there is evidence imagery).
    static let workSize: Int = 256
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The beats of the flash test: one full beat period (480 frames, 8 s at 60 frames per second).
    static let flashBeats: Int = 480
    /// The flash-count window: 60 frames (1 s).
    static let flashWindow: Int = 60
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["cas-001", "cas-021", "cas-041", "cas-061", "cas-081"]
    /// The level drawn at every tier and animated for the flash count.
    static let largestID: String = "cas-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// Beam segments and glass kinds with fewer measured pixels are skipped and counted (SC-002).
    static let leastSegmentPixels: Int = 30
    /// Emitter and receiver spheres with fewer measured pixels are skipped and counted (T-039).
    static let leastEndPixels: Int = 20
    /// The emitter and receiver part flags in uv.x of a flagged beam mesh (research D5, clarification 2).
    static let emitterFlag: Double = 0.5
    static let receiverFlag: Double = 1.0
    /// The yaw turn of the camera-override test, radians.
    static let cameraTurn: Double = 0.5
    /// The view edge of the band measurement: the phone width (1,290 px).
    static let bandSize: Int = 1290
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the held beams' silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far backdrop, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region in any 60-frame window.
    static let flashLimit: Int = 3
    /// The world-y shift of the doctored plinth: above every disc slot (≤ 0.68), so no D4 rule places a vertex.
    static let plinthShift: Double = 1.0

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table), for hues.
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The 12 linear `HueWheel.z12` colours, step 0 … 11 (the candidates of `nearestHue`).
    static let wheelColours: [SIMD3<Double>] = {
        var colours: [SIMD3<Double>] = []
        for step in 0..<12 { colours.append(HueWheel.z12.linear(step: Double(step))) }
        return colours
    }()

    /// The projected coverage of one scene at one size: the held beams, every part, the measured (exclusive, 1-px
    /// eroded) pixels of each SC-002 class, the backdrop, and the layer depth of every pixel.
    struct SceneMasks {
        /// Every held beam part's full coverage.
        let heldBeams: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Measured pixels of the held beams (each covered by its own beam layer only), eroded by 1 px.
        let beamOnly: ProjectedCoverage
        /// Measured pixels of the glass discs, the stone (bases, pads) and the rocks.
        let glassOnly: ProjectedCoverage
        let stoneOnly: ProjectedCoverage
        let rockOnly: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
        /// The number of layers (each beam; glass, stone, tip, rock) covering each pixel, rows top down.
        let depth: [Int]
        /// Every beam part's full coverage by beam index (held or not).
        let beams: [Int: ProjectedCoverage]
    }

    /// The two draws of one level and tier, with its coded parts and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: SpireCurriculumEntry
        let snapshot: SpireSceneSnapshot
        let coded: [SpireScenePart]
        let held: [Bool]
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: SpireCurriculum) throws -> SpireCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingSpireLevel(id: id)
    }

    /// The compiled scene of `entry` at `stacks` (its target when nil) and `tier`.
    static func scene(_ entry: SpireCurriculumEntry, stacks: SpireStacks? = nil,
                      tier: Int = 0) throws -> SpireSceneSnapshot {
        try ColorAlchemySpiresSceneCompiler.compile(entry.level, stacks: stacks ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> SpireLook {
        try SpireLookTable.standard.look(tier: tier)
    }

    /// The disc-coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: SpireSceneSnapshot, level: ColorAlchemySpiresLevel) -> [SpireScenePart] {
        let result: (parts: [SpireScenePart], failures: [String]) = SpireDiscCodes.codedParts(snapshot, level: level)
        #expect(result.failures.isEmpty, "\(level.id): uncoded parts \(result.failures)")
        return result.parts
    }

    /// The effect scene of `entry` at `stacks` (its target when nil) and `tier`.
    static func effectScene(_ entry: SpireCurriculumEntry, stacks: SpireStacks? = nil, tier: Int = 0,
                            reduceFlashing: Bool = false) throws -> EffectScene {
        let look: SpireLook = try Self.look(tier)
        return ColorAlchemySpiresLitDrawing.effectScene(level: entry.level, stacks: stacks ?? entry.target,
                                                        look: look, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing inside an effect scene.
    static func litDrawing(in scene: EffectScene) -> ColorAlchemySpiresLitDrawing? {
        ColorAlchemySpiresLitDrawing.litDrawing(of: scene)
    }

    /// Destroys `host` and checks that no GPU object leaked (the shared `destroyCountingLeaks`).
    static func finish(_ host: RenderHost, _ label: String) {
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
    }

    /// Rec. 709 luminance of the decoded pixel at byte offset `offset` (the shared `FlashCounter.linearLuminance`).
    static func luminance(_ rgba: [UInt8], _ offset: Int) -> Double {
        FlashCounter.linearLuminance(rgba: rgba, offset: offset)
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: SpireSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = ColorAlchemySpiresSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The held flag of every beam at `stacks` (the field's verdicts).
    static func held(_ level: ColorAlchemySpiresLevel, _ stacks: SpireStacks) -> [Bool] {
        var flags: [Bool] = []
        for beam in 0..<level.beams.count {
            flags.append(ColorAlchemySpiresField.beamHolds(level, beam: beam, stacks: stacks))
        }
        return flags
    }

    /// `mesh` restricted to the triangles listed in `triangles` (indices of triangles, not of vertices).
    static func subMesh(_ mesh: Mesh, triangles: [Int]) -> Mesh {
        var copy: Mesh = mesh
        var indices: [UInt32] = []
        indices.reserveCapacity(triangles.count * 3)
        for t in triangles {
            indices.append(mesh.indices[t * 3])
            indices.append(mesh.indices[t * 3 + 1])
            indices.append(mesh.indices[t * 3 + 2])
        }
        copy.indices = indices
        return copy
    }

    /// The code-split sub-meshes of a disc-coded plinth, fixed or tray mesh (analysis A2): per part class (stone,
    /// glass, tip) the triangles whose three vertices share one code; triangles of mixed codes are dropped.
    static func split(_ mesh: Mesh) -> [SpirePartClass: Mesh] {
        var triangles: [SpirePartClass: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3])].x)
            let b: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 1])].x)
            let c: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 2])].x)
            guard a == b, b == c else { continue }
            triangles[SpirePartClass(code: a), default: []].append(t)
        }
        var out: [SpirePartClass: Mesh] = [:]
        for (partClass, list) in triangles { out[partClass] = subMesh(mesh, triangles: list) }
        return out
    }

    /// The code-split sub-meshes of a disc-coded plinth, fixed or tray mesh by disc code 0 … 7 (T-038): per code the
    /// triangles whose three vertices carry that code; triangles of mixed codes are dropped.
    static func codeSplit(_ mesh: Mesh) -> [Int: Mesh] {
        var triangles: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3])].x)
            let b: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 1])].x)
            let c: Int = SpireDiscCodes.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 2])].x)
            guard a == b, b == c else { continue }
            triangles[a, default: []].append(t)
        }
        var out: [Int: Mesh] = [:]
        for (code, list) in triangles { out[code] = subMesh(mesh, triangles: list) }
        return out
    }

    /// The triangles of a flagged beam mesh whose three vertices satisfy `keep` on their uv.x (T-039).
    static func flaggedTriangles(_ mesh: Mesh, keep: (Double) -> Bool) -> [Int] {
        var out: [Int] = []
        for t in 0..<mesh.triangleCount {
            var all: Bool = true
            for corner in 0..<3 where !keep(mesh.uvs[Int(mesh.indices[t * 3 + corner])].x) { all = false }
            if all { out.append(t) }
        }
        return out
    }

    /// The masks of `snapshot` (drawn as `coded`) at `size` × `size` with beam held flags `held` (see the header).
    static func masks(_ snapshot: SpireSceneSnapshot, coded: [SpireScenePart], held: [Bool],
                      size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var beamMeshes: [Mesh] = []
        var beamIndices: [Int] = []
        var beamHeld: [Bool] = []
        var heldMeshes: [Mesh] = []
        var glassMeshes: [Mesh] = []
        var stoneMeshes: [Mesh] = []
        var tipMeshes: [Mesh] = []
        var rockMeshes: [Mesh] = []
        var allMeshes: [Mesh] = []
        for part in coded {
            allMeshes.append(part.mesh)
            switch part.kind {
            case .plinth, .fixed, .tray:
                let pieces: [SpirePartClass: Mesh] = split(part.mesh)
                if let glass = pieces[.glass] { glassMeshes.append(glass) }
                if let stone = pieces[.stone] { stoneMeshes.append(stone) }
                if let tip = pieces[.tip] { tipMeshes.append(tip) }
            case .rock:
                rockMeshes.append(part.mesh)
            case .beam:
                let isHeld: Bool = part.index >= 0 && part.index < held.count && held[part.index]
                beamMeshes.append(part.mesh)
                beamIndices.append(part.index)
                beamHeld.append(isHeld)
                if isHeld { heldMeshes.append(part.mesh) }
            }
        }
        var beamLayers: [ProjectedCoverage] = []
        var beams: [Int: ProjectedCoverage] = [:]
        for (b, mesh) in beamMeshes.enumerated() {
            let layer: ProjectedCoverage = ProjectedCoverage.mask([mesh], viewProjection: matrix, size: size)
            beamLayers.append(layer)
            beams[beamIndices[b]] = layer
        }
        let glass: ProjectedCoverage = ProjectedCoverage.mask(glassMeshes, viewProjection: matrix, size: size)
        let stone: ProjectedCoverage = ProjectedCoverage.mask(stoneMeshes, viewProjection: matrix, size: size)
        let tip: ProjectedCoverage = ProjectedCoverage.mask(tipMeshes, viewProjection: matrix, size: size)
        let rock: ProjectedCoverage = ProjectedCoverage.mask(rockMeshes, viewProjection: matrix, size: size)
        var layers: [ProjectedCoverage] = beamLayers
        layers.append(glass)
        layers.append(stone)
        layers.append(tip)
        layers.append(rock)
        let depth: [Int] = ProjectedCoverage.depth(layers)
        var measuredBeams: [ProjectedCoverage] = []
        for (b, layer) in beamLayers.enumerated() where beamHeld[b] {
            measuredBeams.append(layer.exclusive(depth: depth, erode: 1))
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(allMeshes, viewProjection: matrix, size: size)
        return SceneMasks(heldBeams: ProjectedCoverage.mask(heldMeshes, viewProjection: matrix, size: size),
                          parts: parts, beamOnly: ProjectedCoverage.union(measuredBeams, size: size),
                          glassOnly: glass.exclusive(depth: depth, erode: 1),
                          stoneOnly: stone.exclusive(depth: depth, erode: 1),
                          rockOnly: rock.exclusive(depth: depth, erode: 1), background: parts.background(margin: 1),
                          depth: depth, beams: beams)
    }

    /// Draws `entry` at `stacks` (its target stacks when nil, every beam then checked held), beat 0 and `tier`: the
    /// lit drawing without glow and the effect scene with glow, both on one host at `size` × `size`, then the masks.
    static func measure(_ entry: SpireCurriculumEntry, tier: Int, size: Int = ColorAlchemySpiresLitStillTests.size,
                        stacks: SpireStacks? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: SpireStacks = stacks ?? entry.target
        let snapshot: SpireSceneSnapshot = try scene(entry, stacks: drawn, tier: tier)
        let parts: [SpireScenePart] = coded(snapshot, level: entry.level)
        let look: SpireLook = try Self.look(tier)
        let states: [Bool] = held(entry.level, drawn)
        if stacks == nil {
            let uniforms: SpireBeamUniforms = SpireBeamUniforms(level: entry.level, stacks: entry.target)
            #expect(uniforms.allHeld, "\(id): the beam uniforms hold every beam at the target")
            for (b, isHeld) in states.enumerated() {
                #expect(isHeld, "\(id): beam \(b) is not held at the target")
            }
        }

        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: drawn, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")

        let glowing: EffectScene = try effectScene(entry, stacks: drawn, tier: tier)
        litDrawing(in: glowing)?.setBeat(0)
        host.replaceScene(glowing)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowing.lastError == nil, "\(label): \(String(describing: glowing.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(litDrawing(in: glowing)?.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(litDrawing(in: glowing)?.codeReason == nil, "\(label): every disc is coded")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, snapshot: snapshot, coded: parts, held: states,
                          masks: masks(snapshot, coded: parts, held: states, size: size),
                          withoutGlow: withoutGlow, withGlow: withGlow)
    }

    /// SC-002 luminance order on the lit frame before the glow pass (the glow's spill is SC-005's band): held beam >
    /// glass > stone > rock > backdrop, absent classes skipped and counted (beams, stone and backdrop must be present).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.withoutGlow
        let names: [String] = ["beam", "glass", "stone", "rock", "backdrop"]
        let layers: [[Bool]] = [m.masks.beamOnly.cells, m.masks.glassOnly.cells, m.masks.stoneOnly.cells,
                                m.masks.rockOnly.cells, m.masks.background.cells]
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        var counts: [Int] = []
        for slot in 0..<layers.count {
            var sum: Double = 0
            var pixels: Int = 0
            for p in 0..<layers[slot].count where layers[slot][p] {
                sum += luminance(frame.rgba, p * 4)
                pixels += 1
            }
            counts.append(pixels)
            guard pixels > 0 else { continue }
            let mean: Double = sum / Double(pixels)
            present.append((names[slot], mean))
            line += " \(names[slot])=\(String(format: "%.4f", mean))/\(pixels)"
        }
        line += " skipped=\(layers.count - present.count)"
        print(line)
        #expect(counts[0] > 0, "\(m.id): no held beam pixel")
        #expect(counts[2] > 0, "\(m.id): no stone pixel")
        #expect(counts[4] > 0, "\(m.id): no backdrop pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// The tube triangles of a coded beam mesh by segment (research D5): triangles whose three vertices have
    /// uv.x < 0.25 (tube and cap fans), each in the segment `SpireBeamShading.segment` gives its mean uv.y (a
    /// triangle lies within one cell span, so its interior shades one segment).
    static func segmentTriangles(_ mesh: Mesh, cells: Int) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            var tube: Bool = true
            var arc: Double = 0
            for corner in 0..<3 {
                let uv: Vec2 = mesh.uvs[Int(mesh.indices[t * 3 + corner])]
                if uv.x >= 0.25 { tube = false }
                arc += uv.y / 3
            }
            guard tube else { continue }
            out[SpireBeamShading.segment(arc: arc, cells: cells), default: []].append(t)
        }
        return out
    }

    /// The step 0 … 11 of the `HueWheel.z12` colour whose hue is nearest to that of the linear colour `mean`, and the
    /// angle margin (radians) to the second nearest. The hue is the direction of the chroma vector c − mean(c)·(1, 1,
    /// 1) in the plane normal to grey: the luminance-preserving fit (a mix towards grey) and a scale keep it exactly,
    /// where the normalised rgb ÷ (r + g + b) moves towards white with the fit and favours paler wheel colours.
    static func nearestHue(_ mean: SIMD3<Double>) -> (step: Int, margin: Double) {
        nearest(mean, among: wheelColours)
    }

    /// The index of the colour of `candidates` whose chroma direction (as `nearestHue`) makes the smallest angle with
    /// that of the linear colour `mean`, and the angle margin (radians) to the second nearest.
    static func nearest(_ mean: SIMD3<Double>, among candidates: [SIMD3<Double>]) -> (step: Int, margin: Double) {
        func chroma(_ c: SIMD3<Double>) -> SIMD3<Double> {
            let d: SIMD3<Double> = c - SIMD3<Double>(repeating: c.sum() / 3)
            return d / max((d * d).sum().squareRoot(), 1e-12)
        }
        let target: SIMD3<Double> = chroma(mean)
        var best: Int = 0
        var bestAngle: Double = Double.infinity
        var second: Double = Double.infinity
        for step in 0..<candidates.count {
            let w: SIMD3<Double> = chroma(candidates[step])
            let angle: Double = acos(min(max((target * w).sum(), -1), 1))
            if angle < bestAngle {
                second = bestAngle
                bestAngle = angle
                best = step
            } else if angle < second {
                second = angle
            }
        }
        return (best, second - bestAngle)
    }

    /// SC-002 segment hues on the frame before the glow pass: for every held beam segment with at least 30 measured
    /// pixels (its tube triangles' coverage that no other layer covers) the nearest wheel colour to the mean
    /// chromaticity is the segment's hue (the snapshot part's `hues`, [source] + trace). Returns the checked and
    /// skipped counts.
    @discardableResult
    static func checkSegments(_ m: LitMeasure) -> (checked: Int, skipped: Int) {
        let frame: StillImage = m.withoutGlow
        let size: Int = frame.width
        let matrix: Mat4 = viewProjection(m.snapshot)
        var hues: [Int: [Int]] = [:]
        for part in m.snapshot.parts where part.kind == .beam { hues[part.index] = part.hues }
        var checked: Int = 0
        var skipped: Int = 0
        var worstMargin: Double = Double.infinity
        for part in m.coded where part.kind == .beam {
            guard part.index >= 0, part.index < m.held.count, m.held[part.index],
                  let segmentHues = hues[part.index], segmentHues.count >= 2 else { continue }
            let cells: Int = segmentHues.count - 1
            let bySegment: [Int: [Int]] = segmentTriangles(part.mesh, cells: cells)
            for segment in 0...cells {
                guard let triangles = bySegment[segment] else {
                    skipped += 1
                    continue
                }
                let mask: ProjectedCoverage = ProjectedCoverage.mask([subMesh(part.mesh, triangles: triangles)],
                                                                     viewProjection: matrix, size: size)
                var sum: SIMD3<Double> = .zero
                var pixels: Int = 0
                for p in 0..<mask.cells.count where mask.cells[p] && m.masks.depth[p] == 1 {
                    let o: Int = p * 4
                    sum += SIMD3<Double>(decodeTable[Int(frame.rgba[o])], decodeTable[Int(frame.rgba[o + 1])],
                                         decodeTable[Int(frame.rgba[o + 2])])
                    pixels += 1
                }
                guard pixels >= leastSegmentPixels else {
                    skipped += 1
                    continue
                }
                let nearest: (step: Int, margin: Double) = nearestHue(sum / Double(pixels))
                let want: Int = ((segmentHues[segment] % 12) + 12) % 12
                checked += 1
                if nearest.step == want { worstMargin = min(worstMargin, nearest.margin) }
                #expect(nearest.step == want,
                        Comment(rawValue: "\(m.id): beam \(part.index) segment \(segment) reads hue "
                                + "\(nearest.step), not \(want) (\(pixels) px)"))
            }
        }
        let margin: String = worstMargin.isFinite ? String(format: "%.5f", worstMargin) : "none"
        print("PROBE lit-segments \(m.id) tier=\(m.tier) checked=\(checked) skipped=\(skipped) margin=\(margin)")
        #expect(checked > 0, "\(m.id): no held beam segment has \(leastSegmentPixels) measured pixels")
        return (checked, skipped)
    }

    /// The mean linear colour of `frame` (decoded through `decodeTable`) over the set cells of `mask`, and their count.
    static func meanColour(_ frame: StillImage, _ mask: ProjectedCoverage) -> (mean: SIMD3<Double>, pixels: Int) {
        var sum: SIMD3<Double> = .zero
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            let o: Int = p * 4
            sum += SIMD3<Double>(decodeTable[Int(frame.rgba[o])], decodeTable[Int(frame.rgba[o + 1])],
                                 decodeTable[Int(frame.rgba[o + 2])])
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : .zero, pixels)
    }

    /// T-038 (FR-002): on the frame before the glow pass, every glass kind k with at least 30 measured pixels (the
    /// code-split triangles of code k + 1, covered by no other kind and by the glass layer only, eroded by 1 px) reads,
    /// by chroma angle, nearest to `SpireShading.glassTint(hue: turns[k], look:)` among the tints of the 12 turns.
    /// Returns the checked and skipped kind counts.
    @discardableResult
    static func checkGlassHues(_ m: LitMeasure) throws -> (checked: Int, skipped: Int) {
        let look: SpireLook = try Self.look(m.tier)
        let turns: [Int] = SpireBeamUniforms.turns(m.entry.level)
        let kinds: Int = min(m.entry.level.tray.count, SpireBeamUniforms.kindSlots)
        let size: Int = m.withoutGlow.width
        let matrix: Mat4 = viewProjection(m.snapshot)
        var tints: [SIMD3<Double>] = []
        for turn in 0..<12 { tints.append(SpireShading.glassTint(hue: turn, look: look)) }
        var kindMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: SpireBeamUniforms.kindSlots)
        for part in m.coded where part.kind == .plinth || part.kind == .fixed || part.kind == .tray {
            let pieces: [Int: Mesh] = codeSplit(part.mesh)
            for kind in 0..<SpireBeamUniforms.kindSlots {
                if let mesh = pieces[kind + 1] { kindMeshes[kind].append(mesh) }
            }
        }
        var kindLayers: [ProjectedCoverage] = []
        for meshes in kindMeshes {
            kindLayers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let kindDepth: [Int] = ProjectedCoverage.depth(kindLayers)
        var checked: Int = 0
        var skipped: Int = 0
        var worstMargin: Double = Double.infinity
        var line: String = "PROBE lit-glass-hues \(m.id) tier=\(m.tier)"
        for kind in 0..<kinds {
            var cells: [Bool] = [Bool](repeating: false, count: size * size)
            for p in 0..<cells.count {
                cells[p] = kindLayers[kind].cells[p] && kindDepth[p] == 1 && m.masks.depth[p] == 1
            }
            let measured: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
            let colour: (mean: SIMD3<Double>, pixels: Int) = meanColour(m.withoutGlow, measured)
            guard colour.pixels >= leastSegmentPixels else {
                skipped += 1
                continue
            }
            let closest: (step: Int, margin: Double) = nearest(colour.mean, among: tints)
            checked += 1
            if closest.step == turns[kind] { worstMargin = min(worstMargin, closest.margin) }
            line += " k\(kind)=\(closest.step)/\(turns[kind])/\(colour.pixels)"
            #expect(closest.step == turns[kind],
                    Comment(rawValue: "\(m.id): glass kind \(kind) reads turn \(closest.step), not \(turns[kind]) "
                            + "(\(colour.pixels) px)"))
        }
        let margin: String = worstMargin.isFinite ? String(format: "%.5f", worstMargin) : "none"
        print(line + " checked=\(checked) skipped=\(skipped) margin=\(margin)")
        #expect(checked > 0, "\(m.id): no glass kind has \(leastSegmentPixels) measured pixels")
        return (checked, skipped)
    }

    /// T-039 (FR-003): on the frame before the glow pass, every held beam's emitter sphere (uv.x 0.5 triangles) reads
    /// the beam's source hue and its receiver sphere (uv.x 1) the target hue, as `nearestHue` of the mean linear colour
    /// of the sphere's pixels that no other layer, the beam's tube or its other sphere covers, eroded by 1 px; spheres
    /// with fewer than 20 such pixels are skipped and counted. Returns the checked and skipped sphere counts.
    @discardableResult
    static func checkEnds(_ m: LitMeasure) -> (checked: Int, skipped: Int) {
        let level: ColorAlchemySpiresLevel = m.entry.level
        let size: Int = m.withoutGlow.width
        let matrix: Mat4 = viewProjection(m.snapshot)
        var checked: Int = 0
        var skipped: Int = 0
        var worstMargin: Double = Double.infinity
        for part in m.coded where part.kind == .beam {
            guard part.index >= 0, part.index < m.held.count, part.index < level.beams.count,
                  m.held[part.index] else { continue }
            let tube: [Int] = flaggedTriangles(part.mesh) { (x: Double) -> Bool in x < 0.25 }
            let emitter: [Int] = flaggedTriangles(part.mesh) { (x: Double) -> Bool in
                abs(x - Self.emitterFlag) < 1e-6
            }
            let receiver: [Int] = flaggedTriangles(part.mesh) { (x: Double) -> Bool in
                abs(x - Self.receiverFlag) < 1e-6
            }
            let tubeCover: ProjectedCoverage = ProjectedCoverage.mask([subMesh(part.mesh, triangles: tube)],
                                                                      viewProjection: matrix, size: size)
            let ends: [(name: String, triangles: [Int], other: [Int], hue: Int)] = [
                ("emitter", emitter, receiver, level.beams[part.index].source.rawValue),
                ("receiver", receiver, emitter, level.beams[part.index].target.rawValue)
            ]
            for end in ends {
                let cover: ProjectedCoverage = ProjectedCoverage.mask([subMesh(part.mesh, triangles: end.triangles)],
                                                                      viewProjection: matrix, size: size)
                let other: ProjectedCoverage = ProjectedCoverage.mask([subMesh(part.mesh, triangles: end.other)],
                                                                      viewProjection: matrix, size: size)
                var cells: [Bool] = [Bool](repeating: false, count: size * size)
                for p in 0..<cells.count {
                    cells[p] = cover.cells[p] && !tubeCover.cells[p] && !other.cells[p] && m.masks.depth[p] == 1
                }
                let measured: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
                let colour: (mean: SIMD3<Double>, pixels: Int) = meanColour(m.withoutGlow, measured)
                guard !end.triangles.isEmpty, colour.pixels >= leastEndPixels else {
                    skipped += 1
                    continue
                }
                let nearest: (step: Int, margin: Double) = nearestHue(colour.mean)
                let want: Int = ((end.hue % 12) + 12) % 12
                checked += 1
                if nearest.step == want { worstMargin = min(worstMargin, nearest.margin) }
                #expect(nearest.step == want,
                        Comment(rawValue: "\(m.id): beam \(part.index) \(end.name) reads hue \(nearest.step), "
                                + "not \(want) (\(colour.pixels) px)"))
            }
        }
        let margin: String = worstMargin.isFinite ? String(format: "%.5f", worstMargin) : "none"
        print("PROBE lit-ends \(m.id) tier=\(m.tier) checked=\(checked) skipped=\(skipped) margin=\(margin)")
        #expect(checked > 0, "\(m.id): no emitter or receiver has \(leastEndPixels) measured pixels")
        return (checked, skipped)
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the held beams' silhouettes that is no part), and the far backdrop's
    /// mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowing: StillImage = withGlow ?? m.withGlow
        let plain: StillImage = m.withoutGlow
        let stats: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.heldBeams, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: { (p: Int) -> Double in Self.luminance(glowing.rgba, p * 4) },
            plain: { (p: Int) -> Double in Self.luminance(plain.rgba, p * 4) })
        let gain: Double = stats.gain
        let far: Double = stats.far
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(glowing.width) gain=\(String(format: "%.5f", gain)) "
              + "band=\(stats.band) backdrop=\(String(format: "%.5f", far)) far=\(stats.farCount)")
        return (gain, stats.band, far, stats.farCount)
    }

    /// The keys of the parts of two coded part lists of one level whose meshes differ; nil if the lists disagree.
    static func changedParts(_ before: [SpireScenePart], _ after: [SpireScenePart]) -> [SpirePartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [SpirePartKey] = []
        for i in 0..<before.count {
            let old: SpireScenePart = before[i]
            let new: SpireScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(SpirePartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: ColorAlchemySpiresLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<SpireLitKey>.expectedBuilds(
            builds: builds, programs: programs, retired: retired, changed: changed, parts: parts, classes: classes)
        if expected.bounded {
            #expect(drawing.partBuilds == expected.partBuilds,
                    "\(label): the \(changed) changed parts, then all \(parts) parts once after the bound")
            #expect(drawing.retiredCount == 0, "\(label): the bound released every retired renderer")
            #expect(drawing.programBuilds == expected.programBuilds,
                    "\(label): the retire bound rebuilds each class's program once")
        } else {
            #expect(drawing.partBuilds == expected.partBuilds,
                    "\(label): only the \(changed) changed parts are rebuilt")
            #expect(drawing.programBuilds == expected.programBuilds, "\(label): no program is recompiled")
        }
        return expected.bounded
    }

    /// The renderers the drawing keeps for `snapshot`: one per part and the backdrop quad (a keyed part drawn first).
    static func drawnParts(_ snapshot: SpireSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct lit programs drawn for `snapshot` (spire for plinth, fixed and tray; rock; beam; and the
    /// backdrop quad's own program).
    static func classCount(_ snapshot: SpireSceneSnapshot) -> Int {
        var programs: Set<Int> = [ColorAlchemySpiresShaders.backdropProgram]
        for part in snapshot.parts {
            switch part.kind {
            case .plinth, .fixed, .tray: programs.insert(0)
            case .rock: programs.insert(1)
            case .beam: programs.insert(2)
            }
        }
        return programs.count
    }

    /// A still level's target with the top disc of one plinth lifted back to the tray that flips at least one beam's
    /// held state: the entry, the plinth cell and the new stacks; nil when no still level has one.
    static func stateChangingLift(_ curriculum: SpireCurriculum) throws
        -> (entry: SpireCurriculumEntry, cell: Int, stacks: SpireStacks)? {
        let order: [String] = ["cas-041", "cas-021", "cas-061", "cas-081", "cas-001"]
        for id in order {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let level: ColorAlchemySpiresLevel = entry.level
            let before: [Bool] = held(level, entry.target)
            let cellCount: Int = min(level.cells.count, entry.target.cells.count)
            for cell in 0..<cellCount where level.cells[cell].kind == .plinth && !entry.target.cells[cell].isEmpty {
                var stacks: SpireStacks = entry.target
                stacks.cells[cell].removeLast()
                if held(level, stacks) != before { return (entry, cell, stacks) }
            }
        }
        return nil
    }

    // MARK: - T-R03G0505-021 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        for id in Self.stillIDs {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let phone: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(phone)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0505-021 flashes (SC-006, research D8, D9)

    @Test func beatDoesNotFlash() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: SpireLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for beat in 0..<Self.flashBeats {
            drawing.setBeat(beat)
            let image: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                             time: Double(beat) / 60)
            let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width,
                                                           height: image.height, region: Self.regionSize)
            for region in 0..<min(means.count, series.count) { series[region].append(means[region]) }
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        Self.finish(host, "flashes")

        var worst: Int = 0
        var worstRegion: Int = 0
        for (region, values) in series.enumerated() {
            #expect(values.count == Self.flashBeats, "region \(region): \(values.count) samples")
            let flashes: Int = FlashCounter.mostInWindow(values, window: Self.flashWindow, swing: Self.flashSwing,
                                                         darker: Self.flashDarker)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flashes max=\(worst) region=\(worstRegion) regions=\(series.count) beats=\(Self.flashBeats) "
              + "window=\(Self.flashWindow)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times in one window")
    }

    // MARK: - T-R03G0505-021 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let reduced: EffectScene = try Self.effectScene(entry, tier: 0, reduceFlashing: true)
        Self.litDrawing(in: reduced)?.setBeat(0)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.bandSize, height: Self.bandSize, time: 0)
        #expect(reduced.lastError == nil, "\(String(describing: reduced.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        let order: [String] = reduced.renderer?.lastOrder ?? []
        #expect(order.contains(GlowSetting.flashLimitPassID), "the glow graph's limiter runs: \(order)")
        #expect(!order.contains(EffectScene.flashLimitPassID), "the limiter runs once: \(order)")
        Self.finish(host, "reduce-flashing")
        let base: Double = Self.glowStatistics(full).gain
        let gain: Double = Self.glowStatistics(full, withGlow: image).gain
        let ratio: Double = base > 0 ? gain / base : 0
        print("PROBE reduce-flashing \(full.id) gain=\(String(format: "%.5f", gain)) "
              + "full=\(String(format: "%.5f", base)) ratio=\(String(format: "%.3f", ratio)) "
              + "passes=\(order.joined(separator: ","))")
        #expect(ratio >= 0.3 && ratio <= 0.7, "band gain ratio \(ratio) with Reduce Flashing")
    }

    // MARK: - T-R03G0505-021 Reduce Motion holds the beat (SC-006, FR-005)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-041", in: curriculum)
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let edge: Int = Self.flashSize
        drawing.setReduceMotion(true)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setBeat(Self.heldFrame)
        let held: StillImage = try host.renderOffscreen(width: edge, height: edge,
                                                        time: Double(Self.heldFrame) / 60)
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try host.renderOffscreen(width: edge, height: edge,
                                                          time: Double(Self.heldFrame) / 60)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "held-beat")
        print("PROBE held-beat equal=\(first == held) animated=\(first != moving) frame=\(Self.heldFrame)")
        #expect(first == held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        #expect(first != moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G0505-024 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkOrder(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: ColorAlchemySpiresLevel = entry.level
        var snapshot: SpireSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [SpireScenePart] = Self.coded(snapshot, level: level)
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: SpireSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [SpireScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            for key in changed {
                #expect(key.kind != .plinth && key.kind != .tray,
                        "tier \(tier): \(key.kind.rawValue) \(key.index) has no reduced detail")
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            let look: SpireLook = try Self.look(tier)
            drawing.setLook(look)
            let wanted: EffectGraphDescription = EffectScene.glowGraph(look.glow, reduceFlashing: false)
            if scene.graph != wanted { scene.graph = wanted }
            scene.bypassEffects = look.glow == nil
            _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let bounded: Bool = Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired,
                                                    changed: changed.count, parts: Self.drawnParts(next),
                                                    classes: Self.classCount(next), label: "tier \(tier)")
            if bounded { releases += 1 }
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
            #expect(drawing.fallbackReason == nil, "tier \(tier): \(drawing.fallbackReason ?? "")")
            #expect(scene.bypassEffects == (tier == 3), "tier \(tier): the glow runs exactly when the tier has one")
            snapshot = next
            coded = nextCoded
        }
        print("PROBE lit-tier-steps parts=\(snapshot.parts.count) builds=\(drawing.partBuilds) "
              + "programs=\(drawing.programBuilds) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0505-024 (SC-007; FR-004, FR-010, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-041", in: curriculum)
        let play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(
            play.level, stacks: play.state.stacks, tier: 0)
        let digestBefore: String = snapshot.digest
        let scene: EffectScene = try Self.effectScene(entry, stacks: play.state.stacks, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            Self.litDrawing(in: scene)?.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(Self.litDrawing(in: scene)?.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(
            play.level, stacks: play.state.stacks, tier: 0)
        print("PROBE lit-play \(entry.level.id) state=\(play.state.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheLambertScene() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-021", in: curriculum)
        let snapshot: SpireSceneSnapshot = try Self.scene(entry)
        let look: SpireLook = try Self.look(0)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: entry.target, look: look, reduceFlashing: false)
        setupFailure.failSetupForTesting = true
        let buildFailure: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: entry.target, look: look, reduceFlashing: false)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, ColorAlchemySpiresLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let count: Int = StillProbe.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) lit=\(count) reason=\(drawing.fallbackReason ?? "nil")")
            #expect(drawing.fallbackReason != nil, "\(name): a forced failure reports a reason")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(count > 0, "\(name): the Lambert fallback draws the scene, not an empty frame")
            Self.finish(host, "fallback \(name)")
        }
    }

    /// Plan §Boundary APIs: a snapshot whose first plinth mesh is shifted 1.0 up (above every disc slot, so no
    /// research D4 rule places its vertices) cannot be disc-coded; the drawing records `codeReason`, draws that part
    /// lit untinted (no `fallbackReason`) and draws a non-empty frame.
    @Test func shiftedPlinthSetsTheCodeReason() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-021", in: curriculum)
        let base: SpireSceneSnapshot = try Self.scene(entry)
        var parts: [SpireScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .plinth {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("cas-021 needs a plinth part")
            return
        }
        let plinth: SpireScenePart = parts[slot]
        var shifted: Mesh = plinth.mesh
        for v in 0..<shifted.positions.count {
            let p: Vec3 = shifted.positions[v]
            shifted.positions[v] = Vec3(p.x, p.y + Self.plinthShift, p.z)
        }
        parts[slot] = SpireScenePart(kind: .plinth, index: plinth.index, role: plinth.role, mesh: shifted,
                                     hues: plinth.hues)
        let doctored: SpireSceneSnapshot = SpireSceneSnapshot(
            levelFingerprint: base.levelFingerprint, stacks: base.stacks, tier: base.tier,
            detailTier: base.detailTier, parts: parts, vertexCount: base.vertexCount, drawCalls: base.drawCalls,
            boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)
        let cpu: (parts: [SpireScenePart], failures: [String]) = SpireDiscCodes.codedParts(doctored,
                                                                                           level: entry.level)
        #expect(cpu.failures == ["plinth \(plinth.index)"], "the shifted plinth alone is refused: \(cpu.failures)")

        let look: SpireLook = try Self.look(0)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: entry.target, look: look, reduceFlashing: false)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) plinth=\(plinth.index) lit=\(count) "
              + "reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded plinth is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-001", in: curriculum)
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.workSize
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(StillProbe.litPixels(first) > 0, "the first frame shows the scene")

        drawing.releaseGPU()
        #expect(drawing.gpuParts == 0, "releaseGPU holds no part")
        let afterRelease: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterRelease == first, "the frame after releaseGPU")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context generation")
        let afterRecreate: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterRecreate == first, "the frame on the new context")

        let small: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        #expect(small.width == Self.flashSize && small.height == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterResize == first, "the frame after a resize to 128 px and back")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(drawing.gpuParts == 0, "the memory warning releases every part")
        let afterWarning: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(afterWarning == first, "the frame after the memory warning")

        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-lifecycle release=\(afterRelease == first) context=\(afterRecreate == first) "
              + "resize=\(afterResize == first) warning=\(afterWarning == first)")
        Self.finish(host, "lifecycle")
    }

    /// FR-004: a beam state is a uniform. Lifting one plinth's top disc back to the tray flips some beam's held state
    /// and rebuilds exactly the parts whose coded mesh changed (that plinth and the tray, never a beam); an equal
    /// stacks and a beat change rebuild nothing.
    @Test func beamStateChangeRebuildsNoBeam() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        guard let lift = try Self.stateChangingLift(curriculum) else {
            Issue.record("no one-disc lift of a still level changes a beam's held state")
            return
        }
        let entry: SpireCurriculumEntry = lift.entry
        let level: ColorAlchemySpiresLevel = entry.level
        let before: SpireSceneSnapshot = try Self.scene(entry)
        let after: SpireSceneSnapshot = try Self.scene(entry, stacks: lift.stacks)
        guard let changed = Self.changedParts(Self.coded(before, level: level),
                                              Self.coded(after, level: level)) else {
            Issue.record("a lift changed the part list")
            return
        }
        let heldBefore: [Bool] = Self.held(level, entry.target)
        let heldAfter: [Bool] = Self.held(level, lift.stacks)
        var flipped: Int = 0
        for b in 0..<min(heldBefore.count, heldAfter.count) where heldBefore[b] != heldAfter[b] { flipped += 1 }
        let expected: [SpirePartKey] = [SpirePartKey(kind: .plinth, index: lift.cell),
                                        SpirePartKey(kind: .tray, index: 0)]
        #expect(flipped > 0, "the lift flips at least one held state")
        #expect(changed == expected, "\(level.id): only plinth \(lift.cell) and the tray change: \(changed)")

        let look: SpireLook = try Self.look(0)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: level, stacks: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(before), "every part and the backdrop are built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount

        drawing.update(stacks: lift.stacks)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: Self.drawnParts(after), classes: Self.classCount(after), label: "beam state change")
        let afterUpdate: Int = drawing.partBuilds
        drawing.update(stacks: lift.stacks)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "equal stacks rebuild nothing")
        drawing.setBeat(Self.laterBeat)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "a beat change rebuilds nothing")
        drawing.setBeat(0)

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(drawing.codeReason ?? "")")
        print("PROBE lit-state-rebuilds \(level.id) plinth=\(lift.cell) parts=\(before.parts.count) "
              + "changed=\(changed.count) flipped=\(flipped)")
        Self.finish(host, "state-rebuilds")
    }

    // MARK: - T-R03G0505-040 a dim beam at the start stacks (US3, SC-004)

    /// The first still level whose start stacks leave at least one beam unheld, with those stacks; nil when none does.
    static func startWithDimBeam(_ curriculum: SpireCurriculum) throws
        -> (entry: SpireCurriculumEntry, stacks: SpireStacks)? {
        for id in stillIDs {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let start: SpireStacks = entry.level.startStacks
            if held(entry.level, start).contains(false) { return (entry, start) }
        }
        return nil
    }

    @Test func startStackDimBeamStaysCapped() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        guard let start = try Self.startWithDimBeam(curriculum) else {
            Issue.record("no still level has an unheld beam at its start stacks")
            return
        }
        let m: LitMeasure = try Self.measure(start.entry, tier: 0, stacks: start.stacks)
        let size: Int = m.withoutGlow.width
        var dimLayers: [ProjectedCoverage] = []
        var dimMeasured: [ProjectedCoverage] = []
        for (beam, isHeld) in m.held.enumerated() where !isHeld {
            guard let layer = m.masks.beams[beam] else { continue }
            dimLayers.append(layer)
            dimMeasured.append(layer.exclusive(depth: m.masks.depth, erode: 1))
        }
        #expect(!dimLayers.isEmpty, "\(m.id): the start stacks draw an unheld beam")
        let measured: ProjectedCoverage = ProjectedCoverage.union(dimMeasured, size: size)
        var sum: Double = 0
        var brightest: Double = 0
        var pixels: Int = 0
        for p in 0..<measured.cells.count where measured.cells[p] {
            let value: Double = Self.luminance(m.withoutGlow.rgba, p * 4)
            sum += value
            brightest = max(brightest, value)
            pixels += 1
        }
        let mean: Double = pixels > 0 ? sum / Double(pixels) : 0
        let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: mean)).x
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: SpireShading.dimCap)).x
        // The band outside the dim beams leaves out every part and every pixel within 16 px of a held beam (whose own
        // glow is SC-005's band, not the dim beam's).
        let excluded: ProjectedCoverage = ProjectedCoverage.union(
            [m.masks.parts, m.masks.heldBeams.dilated(radius: Self.farRadius)], size: size)
        let glowing: StillImage = m.withGlow
        let plain: StillImage = m.withoutGlow
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: ProjectedCoverage.union(dimLayers, size: size), parts: excluded, bandRadius: Self.bandRadius,
            farRadius: Self.farRadius, glowing: { (p: Int) -> Double in Self.luminance(glowing.rgba, p * 4) },
            plain: { (p: Int) -> Double in Self.luminance(plain.rgba, p * 4) })
        print("PROBE lit-dim-beam \(m.id) dim=\(dimLayers.count) pixels=\(pixels) "
              + "luminance=\(String(format: "%.5f", mean)) encoded=\(String(format: "%.5f", encoded)) "
              + "cap=\(String(format: "%.5f", cap)) max=\(String(format: "%.5f", brightest)) "
              + "gain=\(String(format: "%.5f", band.gain)) band=\(band.band)")
        #expect(pixels >= Self.leastSegmentPixels, "\(m.id): \(pixels) measured dim beam pixels")
        #expect(encoded <= cap + 1.0 / 255, "\(m.id): dim beam luminance \(mean) (encoded \(encoded)) above the cap")
        #expect(band.band > 0, "\(m.id): the dim beam band holds no pixel")
        #expect(band.gain < Self.bandUnchanged, "\(m.id): the glow adds \(band.gain) around the dim beam")
    }

    // MARK: - T-R03G0505-043 apply, sceneReason, camera, Reduce Flashing (contracts/look.md)

    @Test func applyReachesTheDrawingAndTheScene() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-041", in: curriculum)
        let glowLook: SpireLook = try Self.look(0)
        let plainLook: SpireLook = try Self.look(3)
        #expect(glowLook.glow != nil && plainLook.glow == nil, "tier 0 glows, tier 3 does not")
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        #expect(drawing.look == glowLook && !drawing.reduceFlashing && !scene.bypassEffects && !scene.reduceFlashing)
        #expect(scene.graph == EffectScene.glowGraph(glowLook.glow, reduceFlashing: false))

        ColorAlchemySpiresLitDrawing.apply(glowLook, reduceFlashing: true, to: scene)
        #expect(drawing.reduceFlashing, "Reduce Flashing reaches the drawing")
        #expect(scene.graph == EffectScene.glowGraph(glowLook.glow, reduceFlashing: true), "the limited glow graph")
        #expect(scene.graph != EffectScene.glowGraph(glowLook.glow, reduceFlashing: false))
        #expect(!scene.bypassEffects && !scene.reduceFlashing, "the glow runs with the graph's own limiter")

        ColorAlchemySpiresLitDrawing.apply(plainLook, reduceFlashing: false, to: scene)
        #expect(drawing.look == plainLook && !drawing.reduceFlashing, "the look and the record reach the drawing")
        #expect(scene.graph == EffectGraphDescription.passThrough && scene.bypassEffects, "no glow at tier 3")
        #expect(!scene.reduceFlashing)
        let host: RenderHost = try RenderHost(scene: scene)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.snapshot?.tier == 3, "the drawn snapshot follows the applied tier")
        #expect(StillProbe.litPixels(image) > 0 && drawing.fallbackReason == nil && scene.lastError == nil)
        Self.finish(host, "apply")

        let foreign: EffectScene = EffectScene(content: ClearColorScene(red: 0, green: 0, blue: 0),
                                               graph: EffectGraphDescription.passThrough)
        foreign.bypassEffects = true
        ColorAlchemySpiresLitDrawing.apply(glowLook, reduceFlashing: false, to: foreign)
        #expect(foreign.graph == EffectScene.glowGraph(glowLook.glow, reduceFlashing: false) && !foreign.bypassEffects,
                "a scene without the lit drawing only switches its glow")
        print("PROBE lit-apply \(entry.level.id) tier=\(drawing.snapshot?.tier ?? -1) bypass=\(scene.bypassEffects)")
    }

    @Test func refusedStacksSetTheSceneReason() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-021", in: curriculum)
        var refused: SpireStacks = entry.target
        refused.cells.append([])
        let look: SpireLook = try Self.look(0)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: refused, look: look, reduceFlashing: false)
        let reason: String = drawing.sceneReason ?? ""
        #expect(reason.hasPrefix("scene: "), "stacks of another cell count are refused: \(reason)")
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let empty: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(StillProbe.litPixels(empty) == 0, "with no accepted snapshot only the black clear is drawn")

        drawing.update(stacks: entry.target)
        #expect(drawing.sceneReason == nil, "valid stacks clear the reason")
        let drawn: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(StillProbe.litPixels(drawn) > 0, "the target stacks are drawn")

        drawing.update(stacks: refused)
        #expect(drawing.sceneReason == reason, "the refusal is recorded again, in the same words")
        let kept: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(kept == drawn, "a refused update keeps the previous picture")
        #expect(drawing.fallbackReason == nil && host.lastError == nil)
        print("PROBE lit-scene-reason \(entry.level.id) empty=\(StillProbe.litPixels(empty)) kept=\(kept == drawn) "
              + "reason=\(reason)")
        Self.finish(host, "scene-reason")
    }

    @Test func cameraOverrideAndReduceFlashingRecord() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-041", in: curriculum)
        let snapshot: SpireSceneSnapshot = try Self.scene(entry)
        let look: SpireLook = try Self.look(0)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let edge: Int = Self.workSize
        let framed: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)

        let framing: OrbitCamera = ColorAlchemySpiresSceneCompiler.camera(snapshot)
        drawing.camera = framing
        let same: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        var turned: OrbitCamera = framing
        turned.yaw += Self.cameraTurn
        drawing.camera = turned
        let moved: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.camera = nil
        let reset: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)

        drawing.setReduceFlashing(true)
        #expect(drawing.reduceFlashing, "the Reduce Flashing setting is recorded")
        let limited: StillImage = try host.renderOffscreen(width: edge, height: edge, time: 0)
        drawing.setReduceFlashing(false)
        #expect(!drawing.reduceFlashing)
        #expect(drawing.fallbackReason == nil && host.lastError == nil)
        Self.finish(host, "camera")
        print("PROBE lit-camera \(entry.level.id) same=\(same == framed) turned=\(moved != framed) "
              + "reset=\(reset == framed) reduce-flashing=\(limited == framed)")
        #expect(same == framed, "the framing camera as the override draws the same frame")
        #expect(moved != framed, "a turned camera draws another frame")
        #expect(reset == framed, "a nil camera frames the snapshot again")
        #expect(limited == framed, "the drawing's pixels do not depend on Reduce Flashing")
    }

    // MARK: - T-R03G0505-025 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkSegments(m)
            try Self.checkGlassHues(m)
            // The tint holds on tier 3 too, where no sheen is drawn (FR-R03G0505-009, research I7).
            try Self.checkGlassHues(try Self.measure(entry, tier: 3))
            Self.checkEnds(m)

            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
