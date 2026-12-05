// GradientLocksmithLitStillTests — feature R03-G06-05 T-R03G0605-019, T-R03G0605-022, T-R03G0605-023 (agent F)
// (FR-R03G0605-001 … 012; SC-R03G0605-002, 004, 005, 006, 007, 008; US1 … US5; research D2, D3, D7;
// contracts/look.md). Real GL frames of the lit, glowing lock.
//
// A level is measured with two draws on one host at one size (the pattern of Color Alchemy Spires, research D9
// there): (1) `GradientLocksmithLitDrawing` alone (no glow) and (2) the same drawing wrapped by the shared
// `EffectScene.glowWrapped` with the tier's glow (what `GradientLocksmithLitDrawing.effectScene(...)` builds), both at
// beat 0. The masks are the shared `ProjectedCoverage` of the coded parts (`LockPartCodes.codedParts`) of the compiled
// snapshot under `projection(aspect: 1) · view()` of `GradientLocksmithSceneCompiler.camera` (rows top down, like
// `StillImage`). Class masks come from code-split sub-meshes (research D7): of every wheel part the triangles whose
// three vertices share one code (`VertexCode.code(uvx:scale: LockPartCodes.wheelScale)`: 1 … 12 a glass block at
// spoke code − 1, 0 the metal handle or teeth); of the pins part the triangles whose three vertices share one code
// (scale `LockPartCodes.pinScale`: peg code − 1), split for a held pin into its ring (every vertex at world
// y ≥ `LockShading.headHeight`) and its stem (every vertex below), and taken whole for an unheld pin (dim); each belt
// and the hub by part. A class's measured pixels are those covered by that class's layer only (glass, metal, ring,
// stem, dim, belt, hub), eroded by 1 px; the backdrop is every pixel farther than 1 px from every part. The pin states
// and the open flag are `LockPinUniforms(level:offsets:)` (the core's `judge`), checked against the snapshot's records.
//   - glowBandAndDarkBackground (T-019; SC-005): gl-001, gl-021, gl-041, gl-061 and gl-081 at tier 0 and target
//     offsets, 512 × 512 px: the 4-px band outside the held pegs' rings and the open hub (dilation minus every part,
//     `ProjectedCoverage.glowBand`) gains ≥ 0.02 mean linear luminance from (1) to (2); the backdrop farther than
//     16 px from every part stays below 0.05 in (2). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-019; SC-006; research D7): 480 consecutive beats (one period) of the still level with the
//     most belts at tier 0, 128 × 128 px; every 8 × 8 region shows at most 3 flashes in any 60-frame window
//     (`FlashCounter.mostInWindow`). Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-019; SC-006): gl-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain at 512 × 512. Prints
//     `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-019; SC-006; FR-005): on the flash level with Reduce Motion the frames at frame
//     indices 0 and 137 are byte-equal; without it beat 137 changes the frame (the belt pulse). Prints
//     `PROBE held-beat`.
//   - tiersKeepTheClassOrder (T-022): gl-081 at tiers 0 … 3 keeps SC-002's class order; tier 3's band changes by
//     < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-022): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coded mesh
//     the detail tier changed (or, past the shared retire bound, every part once), recompile no program otherwise and
//     keep `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched (T-022; FR-010): the play and level fingerprints and the snapshot digest are
//     unchanged after 10 lit frames.
//   - fallbackDrawsTheLambertScene (T-022; FR-011): a forced program failure and a build failure after two parts each
//     set `fallbackReason` and draw a non-empty Lambert frame; the host keeps presenting.
//   - lostVertexSetsTheCodeReason (T-022; research D3): a snapshot whose first wheel mesh loses its last vertex (and
//     the triangles using it) cannot be coded (`LockPartCodes.codedParts` names it); the drawing records
//     `codeReason`, keeps `fallbackReason` nil and draws a non-empty lit frame.
//   - lifecycleRedrawsTheFirstFrame (T-022; FR-011): `releaseGPU()`, a context recreation, a resize to 128 px and
//     back, and the memory warning each redraw the first frame byte for byte; 0 leaked GPU objects.
//   - pinStateChangeRebuildsNoPins (T-022; FR-004): from the start to the target offsets of a still level whose pin
//     states differ there, only the wheel parts whose coded mesh changed are rebuilt (never the pins, a belt or the
//     hub: states and hues are uniforms); equal offsets and a beat change rebuild nothing.
//   - startOffsetsDimPegStaysCapped (T-022; US3; SC-004): the first still level whose start offsets leave a pin unheld,
//     tier 0, 512 × 512 px, drawn and not stored: every unheld peg with ≥ 30 measured pixels has its mean linear
//     luminance, sRGB-encoded, within one 8-bit step of the encoded dim cap (`LockShading.dimCap`), and its hue
//     (`HueReading`) nearest to its dim hue ((inner + δ) mod 12). Prints `PROBE lit-dim-peg`.
//   - litStillsShowTheLook (T-023; SC-002, SC-008): the five levels at tier 0, target offsets, beat 0, 256 × 256 px;
//     on the frame before the glow pass the mean luminance falls in the order open hub > held peg ring > glass >
//     metal > backdrop (absent classes skipped and counted; hub, ring, glass and backdrop must be present), and every
//     block with ≥ 30 measured pixels (its code-split triangles covered by no other block and by the glass layer
//     only, eroded by 1 px) reads, by the `HueReading` hue of its mean linear colour, nearest to the `HueWheel.z12`
//     colour of the hue its wheel part shows at that spoke (`part.hues`). Each glowing still prints
//     `PROBE lit-still <id> sha256=<hex>` (`StillProbe`) and, when `VC_WRITE_STILLS` names a folder (the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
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
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

@Suite(.serialized) @MainActor struct GradientLocksmithLitStillTests {
    /// The stored still edge in pixels (research D7).
    static let size: Int = 256
    /// The edge of the glow-band, Reduce Flashing and dim-peg frames in pixels.
    static let bandSize: Int = 512
    /// The edge of the tier, lifecycle and rebuild frames in pixels.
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
    static let stillIDs: [String] = ["gl-001", "gl-021", "gl-041", "gl-061", "gl-081"]
    /// The level drawn at every tier and with Reduce Flashing.
    static let largestID: String = "gl-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// A beat inside the period used to show that the beat alone rebuilds nothing.
    static let laterBeat: Int = 200
    /// Blocks and pegs with fewer measured pixels are skipped and counted (SC-002).
    static let leastPixels: Int = 30
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the held pegs' rings and the open hub, pixels.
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
    /// The program class of the backdrop quad in `classCount` (4, apart from the four part programs 0 … 3).
    static let backdropProgram: Int = GradientLocksmithShaders.backdropProgram

    /// The linear value of each sRGB-encoded byte (the shared `FlashCounter` table), for hues.
    static let decodeTable: [Double] = FlashCounter.decodeTable

    /// The `HueReading` hue in degrees of each of the 12 linear `HueWheel.z12` colours, step 0 … 11.
    static let wheelHues: [Double] = {
        var hues: [Double] = []
        for step in 0..<12 { hues.append(HueReading.hue(HueWheel.z12.linear(step: Double(step))) ?? 0) }
        return hues
    }()

    /// The projected coverage of one scene at one size (see the file header).
    struct SceneMasks {
        /// The glow's sources: the held pegs' rings and, when the lock is open, the hub.
        let glowSource: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Measured pixels (eroded by 1 px) of the hub and the glass blocks (covered by that class's layer only) and
        /// of the held rings and the metal handles and teeth (covered by no layer but the glass under them).
        let hubOnly: ProjectedCoverage
        let ringOnly: ProjectedCoverage
        let glassOnly: ProjectedCoverage
        let metalOnly: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
        /// The number of class layers covering each pixel, rows top down.
        let depth: [Int]
        /// Every peg's whole coverage by pin index.
        let pegs: [Int: ProjectedCoverage]
        /// Cells covered by metal, a held ring, a stem, a belt or the hub (every layer but the glass and the dim pegs).
        let covered: [Bool]
    }

    /// The two draws of one level, tier and offsets, with the coded parts, pin states and masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: LockCurriculumEntry
        let offsets: LockOffsets
        let snapshot: LockSceneSnapshot
        let coded: [LockScenePart]
        let pins: LockPinUniforms
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: LockCurriculum) throws -> LockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingLockLevel(id: id)
    }

    /// The compiled scene of `entry` at `offsets` (its target when nil) and `tier`.
    static func scene(_ entry: LockCurriculumEntry, offsets: LockOffsets? = nil,
                      tier: Int = 0) throws -> LockSceneSnapshot {
        try GradientLocksmithSceneCompiler.compile(entry.level, offsets: offsets ?? entry.target, tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> LockLook {
        try LockLookTable.standard.look(tier: tier)
    }

    /// The coded parts of `snapshot` as the lit drawing draws them; a refused part is recorded as an issue.
    static func coded(_ snapshot: LockSceneSnapshot, level: GradientLocksmithLevel) -> [LockScenePart] {
        let result: (parts: [LockScenePart], reason: String?) = LockPartCodes.codedParts(snapshot, level: level)
        #expect(result.reason == nil, "\(level.id): uncoded parts \(result.reason ?? "")")
        return result.parts
    }

    /// The lit drawing of `entry` at `offsets` (its target when nil) with the look of `tier`.
    static func drawing(_ entry: LockCurriculumEntry, offsets: LockOffsets? = nil, tier: Int = 0,
                        reduceFlashing: Bool = false) throws -> GradientLocksmithLitDrawing {
        GradientLocksmithLitDrawing(level: entry.level, offsets: offsets ?? entry.target, look: try look(tier),
                                    reduceFlashing: reduceFlashing)
    }

    /// `drawing` wrapped in the shared effect scene with the glow of `tier`'s look (as `effectScene(...)` does).
    static func glowing(_ drawing: GradientLocksmithLitDrawing, tier: Int,
                        reduceFlashing: Bool = false) throws -> EffectScene {
        EffectScene.glowWrapped(content: drawing, glow: try look(tier).glow, reduceFlashing: reduceFlashing)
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
    static func viewProjection(_ snapshot: LockSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = GradientLocksmithSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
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

    /// The triangles of a coded mesh by code (research D7): per code the triangles whose three vertices decode
    /// (`VertexCode.code(uvx:scale:)`) to that code; triangles of mixed codes are dropped.
    static func codeTriangles(_ mesh: Mesh, scale: Int) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for t in 0..<mesh.triangleCount {
            let a: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3])].x, scale: scale)
            let b: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 1])].x, scale: scale)
            let c: Int = VertexCode.code(uvx: mesh.uvs[Int(mesh.indices[t * 3 + 2])].x, scale: scale)
            guard a == b, b == c else { continue }
            out[a, default: []].append(t)
        }
        return out
    }

    /// The triangles of `triangles` whose three vertices lie at world y ≥ `LockShading.headHeight` (`head` true) or
    /// all below it (`head` false); triangles across the threshold are dropped.
    static func headTriangles(_ mesh: Mesh, _ triangles: [Int], head: Bool) -> [Int] {
        var out: [Int] = []
        for t in triangles {
            var above: Int = 0
            for corner in 0..<3 where mesh.positions[Int(mesh.indices[t * 3 + corner])].y >= LockShading.headHeight {
                above += 1
            }
            if head ? above == 3 : above == 0 { out.append(t) }
        }
        return out
    }

    /// The masks of `snapshot` (drawn as `coded`) at `size` × `size` with the pin states `pins` (see the header).
    static func masks(_ snapshot: LockSceneSnapshot, coded: [LockScenePart], pins: LockPinUniforms,
                      size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var glass: [Mesh] = []
        var metal: [Mesh] = []
        var rings: [Mesh] = []
        var stems: [Mesh] = []
        var dims: [Mesh] = []
        var belts: [Mesh] = []
        var hubs: [Mesh] = []
        var all: [Mesh] = []
        var pegs: [Int: ProjectedCoverage] = [:]
        for part in coded {
            all.append(part.mesh)
            switch part.kind {
            case .wheel:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: LockPartCodes.wheelScale)
                for (code, triangles) in byCode {
                    if code == 0 {
                        metal.append(subMesh(part.mesh, triangles: triangles))
                    } else {
                        glass.append(subMesh(part.mesh, triangles: triangles))
                    }
                }
            case .pins:
                let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: LockPartCodes.pinScale)
                for (code, triangles) in byCode where code >= 1 {
                    let pin: Int = code - 1
                    pegs[pin] = ProjectedCoverage.mask([subMesh(part.mesh, triangles: triangles)],
                                                       viewProjection: matrix, size: size)
                    let held: Bool = pin < pins.held.count && pins.held[pin]
                    if held {
                        rings.append(subMesh(part.mesh, triangles: headTriangles(part.mesh, triangles, head: true)))
                        stems.append(subMesh(part.mesh, triangles: headTriangles(part.mesh, triangles, head: false)))
                    } else {
                        dims.append(subMesh(part.mesh, triangles: triangles))
                    }
                }
            case .belt:
                belts.append(part.mesh)
            case .hub:
                hubs.append(part.mesh)
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in [glass, metal, rings, stems, dims, belts, hubs] {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let depth: [Int] = ProjectedCoverage.depth(layers)
        let parts: ProjectedCoverage = ProjectedCoverage.mask(all, viewProjection: matrix, size: size)
        var sources: [ProjectedCoverage] = [layers[2]]
        if pins.open { sources.append(layers[6]) }
        return SceneMasks(glowSource: ProjectedCoverage.union(sources, size: size), parts: parts,
                          hubOnly: layers[6].exclusive(depth: depth, erode: 1),
                          ringOnly: aboveGlass(layers, 2),
                          glassOnly: layers[0].exclusive(depth: depth, erode: 1),
                          metalOnly: aboveGlass(layers, 1),
                          background: parts.background(margin: 1), depth: depth, pegs: pegs,
                          covered: ProjectedCoverage.union([layers[1], layers[2], layers[3], layers[5], layers[6]],
                                                           size: size).cells)
    }

    /// The cells of layer `index` (2 held rings, 1 metal) that no layer but the glass covers, metal eroded by one
    /// cell. A peg head stands at `headHeight` 0.27 and a handle or tooth on top of its wheel's blocks, so where such
    /// a part and a glass block share a cell the part is in front; `exclusive(depth:)` would drop nearly every such
    /// cell, since each peg, handle and tooth stands on a wheel. Every other layer is excluded.
    static func aboveGlass(_ layers: [ProjectedCoverage], _ index: Int) -> ProjectedCoverage {
        let layer: ProjectedCoverage = layers[index]
        var cells: [Bool] = layer.cells
        for other in 1..<layers.count where other != index {
            for p in 0..<cells.count where layers[other].cells[p] { cells[p] = false }
        }
        // A held ring is a thin band (a few cells at 256 px on the largest lock): rings are not eroded.
        return ProjectedCoverage(size: layer.size, cells: cells).eroded(radius: index == 2 ? 0 : 1)
    }

    /// The pin states of `entry` at `offsets`, checked against the snapshot's records (the core's `judge`).
    static func pinStates(_ entry: LockCurriculumEntry, offsets: LockOffsets,
                          snapshot: LockSceneSnapshot) -> LockPinUniforms {
        let pins: LockPinUniforms = LockPinUniforms(level: entry.level, offsets: offsets)
        #expect(pins.held.count == snapshot.pins.count, "\(entry.level.id): one state per pin")
        for (i, record) in snapshot.pins.enumerated() where i < pins.held.count {
            #expect(pins.held[i] == record.holds, "\(entry.level.id): pin \(i) state")
        }
        #expect(pins.open == GradientLocksmithLock.judge(entry.level, offsets: offsets).isOpen,
                "\(entry.level.id): the open flag is the core's")
        return pins
    }

    /// Draws `entry` at `offsets` (its target offsets when nil, where every pin is then checked held and the lock
    /// open), beat 0 and `tier`: the lit drawing without glow and the glowing effect scene, both on one host at
    /// `size` × `size`, then the masks.
    static func measure(_ entry: LockCurriculumEntry, tier: Int, size: Int = GradientLocksmithLitStillTests.size,
                        offsets: LockOffsets? = nil) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let drawn: LockOffsets = offsets ?? entry.target
        let snapshot: LockSceneSnapshot = try scene(entry, offsets: drawn, tier: tier)
        let parts: [LockScenePart] = coded(snapshot, level: entry.level)
        let pins: LockPinUniforms = pinStates(entry, offsets: drawn, snapshot: snapshot)
        if offsets == nil {
            #expect(pins.open, "\(id): the lock is open at the target offsets")
            for (i, held) in pins.held.enumerated() {
                #expect(held, "\(id): pin \(i) is not held at the target offsets")
            }
        }

        let plain: GradientLocksmithLitDrawing = try drawing(entry, offsets: drawn, tier: tier)
        plain.setBeat(0)
        let host: RenderHost = try RenderHost(scene: plain)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plain.fallbackReason == nil, "\(label): \(plain.fallbackReason ?? "")")
        #expect(plain.codeReason == nil, "\(label): \(plain.codeReason ?? "")")

        let lit: GradientLocksmithLitDrawing = try drawing(entry, offsets: drawn, tier: tier)
        lit.setBeat(0)
        let glowingScene: EffectScene = try glowing(lit, tier: tier)
        host.replaceScene(glowingScene)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowingScene.lastError == nil, "\(label): \(String(describing: glowingScene.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(lit.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(lit.codeReason == nil, "\(label): every part is coded")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, offsets: drawn, snapshot: snapshot, coded: parts,
                          pins: pins, masks: masks(snapshot, coded: parts, pins: pins, size: size),
                          withoutGlow: withoutGlow, withGlow: withGlow)
    }

    /// The mean linear luminance of `frame` over the set cells of `mask`, and their count.
    static func meanLuminance(_ frame: StillImage, _ mask: ProjectedCoverage) -> (mean: Double, pixels: Int) {
        var sum: Double = 0
        var pixels: Int = 0
        for p in 0..<mask.cells.count where mask.cells[p] {
            sum += luminance(frame.rgba, p * 4)
            pixels += 1
        }
        return (pixels > 0 ? sum / Double(pixels) : 0, pixels)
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

    /// The step 0 … 11 of the `HueWheel.z12` colour whose `HueReading` hue is nearest to that of `colour`, and the
    /// margin in degrees to the second nearest; nil for a grey colour.
    static func nearestHue(_ colour: SIMD3<Double>) -> (step: Int, margin: Double)? {
        guard let hue = HueReading.hue(colour) else { return nil }
        var best: Int = 0
        var bestDistance: Double = Double.infinity
        var second: Double = Double.infinity
        for step in 0..<wheelHues.count {
            let d: Double = HueReading.distance(hue, wheelHues[step])
            if d < bestDistance {
                second = bestDistance
                bestDistance = d
                best = step
            } else if d < second {
                second = d
            }
        }
        return (best, second - bestDistance)
    }

    /// SC-002 luminance order on the lit frame before the glow pass (the glow's spill is SC-005's band): open hub >
    /// held peg ring > glass > metal > backdrop, absent classes skipped and counted (the hub, the rings, the glass and
    /// the backdrop must be present at the target offsets).
    static func checkOrder(_ m: LitMeasure) {
        let frame: StillImage = m.withoutGlow
        let names: [String] = ["hub", "ring", "glass", "metal", "backdrop"]
        let layers: [ProjectedCoverage] = [m.masks.hubOnly, m.masks.ringOnly, m.masks.glassOnly, m.masks.metalOnly,
                                           m.masks.background]
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        var counts: [Int] = []
        for slot in 0..<layers.count {
            let reading: (mean: Double, pixels: Int) = meanLuminance(frame, layers[slot])
            counts.append(reading.pixels)
            // The optional metal class is compared only with enough pixels for a mean (not a lone highlight).
            guard reading.pixels >= (slot == 3 ? leastPixels : 1) else { continue }
            present.append((names[slot], reading.mean))
            line += " \(names[slot])=\(String(format: "%.4f", reading.mean))/\(reading.pixels)"
        }
        line += " skipped=\(layers.count - present.count)"
        print(line)
        #expect(counts[0] > 0, "\(m.id): no hub pixel")
        #expect(counts[1] > 0, "\(m.id): no held ring pixel")
        #expect(counts[2] > 0, "\(m.id): no glass pixel")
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

    /// SC-002 block hues on the frame before the glow pass: every block (wheel w, spoke p) with at least 30 measured
    /// pixels (its code p + 1 triangles, covered by no other block and by the glass layer only, eroded by 1 px) reads
    /// nearest to the wheel colour of `part.hues[p]`. Returns the checked and skipped counts.
    @discardableResult
    static func checkBlocks(_ m: LitMeasure) -> (checked: Int, skipped: Int) {
        let frame: StillImage = m.withoutGlow
        let size: Int = frame.width
        let matrix: Mat4 = viewProjection(m.snapshot)
        var hues: [Int: [Int]] = [:]
        for part in m.snapshot.parts where part.kind == .wheel { hues[part.index] = part.hues }
        var blocks: [(wheel: Int, spoke: Int, layer: ProjectedCoverage)] = []
        for part in m.coded where part.kind == .wheel {
            let byCode: [Int: [Int]] = codeTriangles(part.mesh, scale: LockPartCodes.wheelScale)
            for code in byCode.keys.sorted() where code >= 1 {
                guard let triangles = byCode[code] else { continue }
                let layer: ProjectedCoverage = ProjectedCoverage.mask([subMesh(part.mesh, triangles: triangles)],
                                                                      viewProjection: matrix, size: size)
                blocks.append((part.index, code - 1, layer))
            }
        }
        var layers: [ProjectedCoverage] = []
        for block in blocks { layers.append(block.layer) }
        let blockDepth: [Int] = ProjectedCoverage.depth(layers)
        var checked: Int = 0
        var skipped: Int = 0
        var worstMargin: Double = Double.infinity
        for block in blocks {
            var cells: [Bool] = [Bool](repeating: false, count: size * size)
            for p in 0..<cells.count {
                cells[p] = block.layer.cells[p] && blockDepth[p] == 1 && m.masks.depth[p] == 1
            }
            let measured: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
            let colour: (mean: SIMD3<Double>, pixels: Int) = meanColour(frame, measured)
            guard colour.pixels >= leastPixels, let shown = hues[block.wheel], block.spoke < shown.count else {
                skipped += 1
                continue
            }
            let want: Int = ((shown[block.spoke] % 12) + 12) % 12
            let read: (step: Int, margin: Double)? = nearestHue(colour.mean)
            checked += 1
            if let read, read.step == want { worstMargin = min(worstMargin, read.margin) }
            #expect(read?.step == want,
                    Comment(rawValue: "\(m.id): wheel \(block.wheel) spoke \(block.spoke) reads hue "
                            + "\(read.map { String($0.step) } ?? "grey"), not \(want) (\(colour.pixels) px)"))
        }
        let margin: String = worstMargin.isFinite ? String(format: "%.3f", worstMargin) : "none"
        print("PROBE lit-blocks \(m.id) tier=\(m.tier) checked=\(checked) skipped=\(skipped) margin=\(margin)")
        #expect(checked > 0, "\(m.id): no block has \(leastPixels) measured pixels")
        return (checked, skipped)
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the held rings and the open hub that is no part), and the far
    /// backdrop's mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowingFrame: StillImage = withGlow ?? m.withGlow
        let plain: StillImage = m.withoutGlow
        let stats: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: m.masks.glowSource, parts: m.masks.parts, bandRadius: bandRadius, farRadius: farRadius,
            glowing: { (p: Int) -> Double in Self.luminance(glowingFrame.rgba, p * 4) },
            plain: { (p: Int) -> Double in Self.luminance(plain.rgba, p * 4) })
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(glowingFrame.width) "
              + "gain=\(String(format: "%.5f", stats.gain)) band=\(stats.band) "
              + "backdrop=\(String(format: "%.5f", stats.far)) far=\(stats.farCount)")
        return (stats.gain, stats.band, stats.far, stats.farCount)
    }

    /// The keys of the parts of two coded part lists of one level whose meshes differ; nil if the lists disagree.
    static func changedParts(_ before: [LockScenePart], _ after: [LockScenePart]) -> [LockPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [LockPartKey] = []
        for i in 0..<before.count {
            let old: LockScenePart = before[i]
            let new: LockScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(LockPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: GradientLocksmithLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let expected: LitRebuildExpectation = LitPartDrawing<LockLitKey>.expectedBuilds(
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
    static func drawnParts(_ snapshot: LockSceneSnapshot) -> Int { snapshot.parts.count + 1 }

    /// The number of distinct programs drawn for `snapshot` (wheel 0, pins 1, belt 2, hub 3, and the backdrop's own).
    static func classCount(_ snapshot: LockSceneSnapshot) -> Int {
        var programs: Set<Int> = [backdropProgram]
        for part in snapshot.parts {
            switch part.kind {
            case .wheel: programs.insert(0)
            case .pins: programs.insert(1)
            case .belt: programs.insert(2)
            case .hub: programs.insert(3)
            }
        }
        return programs.count
    }

    /// The number of belts of `level` (one per geared wheel).
    static func beltCount(_ level: GradientLocksmithLevel) -> Int {
        var count: Int = 0
        for wheel in level.wheels where wheel.kind == .geared { count += 1 }
        return count
    }

    /// The still level with the most belts (the first on a tie): the flash and held-beat level (research D7).
    static func flashEntry(_ curriculum: LockCurriculum) throws -> LockCurriculumEntry {
        var best: LockCurriculumEntry = try entry(stillIDs[0], in: curriculum)
        for id in stillIDs.dropFirst() {
            let candidate: LockCurriculumEntry = try entry(id, in: curriculum)
            if beltCount(candidate.level) > beltCount(best.level) { best = candidate }
        }
        return best
    }

    /// `mesh` without its last vertex and without every triangle that uses it (the doctored wheel of the code test).
    static func withoutLastVertex(_ mesh: Mesh) -> Mesh {
        var copy: Mesh = mesh
        let last: UInt32 = UInt32(mesh.positions.count - 1)
        copy.positions.removeLast()
        if copy.normals.count > Int(last) { copy.normals.removeLast() }
        if copy.uvs.count > Int(last) { copy.uvs.removeLast() }
        var indices: [UInt32] = []
        indices.reserveCapacity(mesh.indices.count)
        for t in 0..<mesh.triangleCount {
            let a: UInt32 = mesh.indices[t * 3]
            let b: UInt32 = mesh.indices[t * 3 + 1]
            let c: UInt32 = mesh.indices[t * 3 + 2]
            if a == last || b == last || c == last { continue }
            indices.append(a)
            indices.append(b)
            indices.append(c)
        }
        copy.indices = indices
        return copy
    }

    // MARK: - T-R03G0605-019 glow band and dark backdrop (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        for id in Self.stillIDs {
            let entry: LockCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0605-019 flashes (SC-006, research D7)

    @Test func beatDoesNotFlash() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.flashEntry(curriculum)
        let look: LockLook = try Self.look(0)
        #expect(look.beatPeriod == Self.flashBeats, "the flash test draws one beat period")
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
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
        print("PROBE flashes \(entry.level.id) belts=\(Self.beltCount(entry.level)) max=\(worst) "
              + "region=\(worstRegion) regions=\(series.count) beats=\(Self.flashBeats) window=\(Self.flashWindow)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times in one window")
    }

    // MARK: - T-R03G0605-019 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry, reduceFlashing: true)
        drawing.setBeat(0)
        let reduced: EffectScene = try Self.glowing(drawing, tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.bandSize, height: Self.bandSize, time: 0)
        #expect(reduced.lastError == nil, "\(String(describing: reduced.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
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

    // MARK: - T-R03G0605-019 Reduce Motion holds the beat (SC-006, FR-005)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.flashEntry(curriculum)
        #expect(Self.beltCount(entry.level) > 0, "\(entry.level.id): the held-beat level has a belt to pulse")
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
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
        print("PROBE held-beat \(entry.level.id) equal=\(first == held) animated=\(first != moving) "
              + "frame=\(Self.heldFrame)")
        #expect(first == held, "with Reduce Motion frames 0 and \(Self.heldFrame) are byte-equal")
        #expect(first != moving, "without Reduce Motion beat \(Self.heldFrame) changes the frame")
    }

    // MARK: - T-R03G0605-022 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: GradientLocksmithLevel = entry.level
        var snapshot: LockSceneSnapshot = try Self.scene(entry, tier: 0)
        var coded: [LockScenePart] = Self.coded(snapshot, level: level)
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(snapshot), "every part and the backdrop are built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: LockSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextCoded: [LockScenePart] = Self.coded(next, level: level)
            guard let changed = Self.changedParts(coded, nextCoded) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            let look: LockLook = try Self.look(tier)
            drawing.setLook(look)
            scene.applyGlow(look.glow, reduceFlashing: false)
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
        print("PROBE lit-tier-steps \(level.id) parts=\(snapshot.parts.count) builds=\(drawing.partBuilds) "
              + "programs=\(drawing.programBuilds) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0605-022 (SC-007; FR-004, FR-010, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-041", in: curriculum)
        let play: GradientLocksmithPlay = GradientLocksmithPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: LockSceneSnapshot = try Self.scene(entry, offsets: play.state.offsets)
        let digestBefore: String = snapshot.digest
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry, offsets: play.state.offsets)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            drawing.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(drawing.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: LockSceneSnapshot = try Self.scene(entry, offsets: play.state.offsets)
        print("PROBE lit-play \(entry.level.id) state=\(play.state.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheLambertScene() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-021", in: curriculum)
        let snapshot: LockSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: GradientLocksmithLitDrawing = try Self.drawing(entry)
        setupFailure.failSetupForTesting = true
        let buildFailure: GradientLocksmithLitDrawing = try Self.drawing(entry)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, GradientLocksmithLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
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

    /// Research D3: a snapshot whose first wheel mesh lost its last vertex (and the triangles using it) cannot be
    /// coded, since its vertex total no longer equals the runs; the drawing records `codeReason`, draws that part lit
    /// untinted (no `fallbackReason`) and draws a non-empty frame.
    @Test func lostVertexSetsTheCodeReason() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-021", in: curriculum)
        let base: LockSceneSnapshot = try Self.scene(entry)
        var parts: [LockScenePart] = base.parts
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .wheel {
            replaced = i
            break
        }
        guard let slot = replaced else {
            Issue.record("gl-021 needs a wheel part")
            return
        }
        let wheel: LockScenePart = parts[slot]
        let doctoredMesh: Mesh = Self.withoutLastVertex(wheel.mesh)
        #expect(doctoredMesh.positions.count == wheel.mesh.positions.count - 1, "one vertex is removed")
        parts[slot] = LockScenePart(kind: .wheel, index: wheel.index, role: wheel.role, mesh: doctoredMesh,
                                    hues: wheel.hues)
        let doctored: LockSceneSnapshot = LockSceneSnapshot(
            levelFingerprint: base.levelFingerprint, offsets: base.offsets, tier: base.tier,
            detailTier: base.detailTier, parts: parts, pins: base.pins, vertexCount: base.vertexCount - 1,
            drawCalls: base.drawCalls, boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)
        let cpu: (parts: [LockScenePart], reason: String?) = LockPartCodes.codedParts(doctored, level: entry.level)
        let cpuReason: String = cpu.reason ?? ""
        #expect(cpuReason.contains("wheel \(wheel.index)"), "the doctored wheel alone is refused: \(cpuReason)")
        #expect(cpu.parts.count == base.parts.count, "every part is still drawn")

        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = StillProbe.litPixels(image)
        print("PROBE lit-code \(entry.level.id) wheel=\(wheel.index) lit=\(count) "
              + "reason=\(drawing.codeReason ?? "nil")")
        #expect(drawing.codeReason != nil, "the uncoded wheel is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "code")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-001", in: curriculum)
        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry)
        let scene: EffectScene = try Self.glowing(drawing, tier: 0)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.workSize
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(StillProbe.litPixels(first) > 0, "the first frame shows the scene")
        #expect(drawing.gpuParts > 0, "the first frame builds the parts")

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

    /// FR-004: pin states and hues are uniforms. From the start offsets to the target offsets of the first still level
    /// whose pin states differ there, only the wheel parts whose coded mesh changed are rebuilt (never the pins, a belt
    /// or the hub); equal offsets and a beat change rebuild nothing.
    @Test func pinStateChangeRebuildsNoPins() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        var found: LockCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: LockCurriculumEntry = try Self.entry(id, in: curriculum)
            let start: LockPinUniforms = LockPinUniforms(level: candidate.level, offsets: candidate.level.startOffsets)
            let target: LockPinUniforms = LockPinUniforms(level: candidate.level, offsets: candidate.target)
            if start.held != target.held {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            Issue.record("no still level changes a pin state from its start to its target offsets")
            return
        }
        let level: GradientLocksmithLevel = entry.level
        let start: LockOffsets = level.startOffsets
        let before: LockSceneSnapshot = try Self.scene(entry, offsets: start)
        let after: LockSceneSnapshot = try Self.scene(entry)
        guard let changed = Self.changedParts(Self.coded(before, level: level), Self.coded(after, level: level)) else {
            Issue.record("the offsets change changed the part list")
            return
        }
        for key in changed {
            #expect(key.kind == .wheel, "\(level.id): \(key.kind.rawValue) \(key.index) changes with the offsets")
        }
        let heldBefore: [Bool] = LockPinUniforms(level: level, offsets: start).held
        let heldAfter: [Bool] = LockPinUniforms(level: level, offsets: entry.target).held
        var flipped: Int = 0
        for i in 0..<min(heldBefore.count, heldAfter.count) where heldBefore[i] != heldAfter[i] { flipped += 1 }
        #expect(flipped > 0, "the offsets change flips at least one pin state")

        let drawing: GradientLocksmithLitDrawing = try Self.drawing(entry, offsets: start)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == Self.drawnParts(before), "every part and the backdrop are built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount

        drawing.update(offsets: entry.target)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: Self.drawnParts(after), classes: Self.classCount(after), label: "pin state change")
        let afterUpdate: Int = drawing.partBuilds
        drawing.update(offsets: entry.target)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "equal offsets rebuild nothing")
        drawing.setBeat(Self.laterBeat)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "a beat change rebuilds nothing")
        drawing.setBeat(0)

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(drawing.codeReason ?? "")")
        print("PROBE lit-state-rebuilds \(level.id) parts=\(before.parts.count) changed=\(changed.count) "
              + "flipped=\(flipped)")
        Self.finish(host, "state-rebuilds")
    }

    // MARK: - T-R03G0605-022 a dim peg at the start offsets (US3, SC-004)

    @Test func startOffsetsDimPegStaysCapped() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        var found: LockCurriculumEntry?
        for id in Self.stillIDs {
            let candidate: LockCurriculumEntry = try Self.entry(id, in: curriculum)
            let start: LockPinUniforms = LockPinUniforms(level: candidate.level, offsets: candidate.level.startOffsets)
            if start.held.contains(false) {
                found = candidate
                break
            }
        }
        guard let entry = found else {
            Issue.record("no still level has an unheld pin at its start offsets")
            return
        }
        let m: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize, offsets: entry.level.startOffsets)
        let size: Int = m.withoutGlow.width
        let cap: Double = LitShading.encode(SIMD3<Double>(repeating: LockShading.dimCap)).x
        var checked: Int = 0
        var skipped: Int = 0
        var line: String = "PROBE lit-dim-peg \(m.id)"
        for (pin, held) in m.pins.held.enumerated() where !held {
            guard let layer = m.masks.pegs[pin] else {
                skipped += 1
                continue
            }
            var cells: [Bool] = [Bool](repeating: false, count: size * size)
            // The peg stands on a wheel: its cells over glass count, those under any other part or peg do not.
            for p in 0..<cells.count { cells[p] = layer.cells[p] && !m.masks.covered[p] }
            for (other, otherLayer) in m.masks.pegs where other != pin {
                for p in 0..<cells.count where otherLayer.cells[p] { cells[p] = false }
            }
            let measured: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
            let reading: (mean: Double, pixels: Int) = Self.meanLuminance(m.withoutGlow, measured)
            guard reading.pixels >= Self.leastPixels else {
                skipped += 1
                continue
            }
            let encoded: Double = LitShading.encode(SIMD3<Double>(repeating: reading.mean)).x
            let colour: (mean: SIMD3<Double>, pixels: Int) = Self.meanColour(m.withoutGlow, measured)
            let want: Int = pin < m.pins.dim.count ? m.pins.dim[pin] : -1
            let read: (step: Int, margin: Double)? = Self.nearestHue(colour.mean)
            checked += 1
            line += " p\(pin)=\(String(format: "%.5f", encoded))/\(read.map { String($0.step) } ?? "grey")/\(want)"
                + "/\(reading.pixels)"
            #expect(encoded <= cap + 1.0 / 255,
                    "\(m.id): dim peg \(pin) luminance \(reading.mean) (encoded \(encoded)) above the cap \(cap)")
            #expect(read?.step == want, "\(m.id): dim peg \(pin) reads hue \(read?.step ?? -1), not \(want)")
        }
        print(line + " cap=\(String(format: "%.5f", cap)) checked=\(checked) skipped=\(skipped)")
        #expect(checked > 0, "\(m.id): no unheld peg has \(Self.leastPixels) measured pixels")
    }

    // MARK: - T-R03G0605-023 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stillIDs {
            let entry: LockCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkBlocks(m)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: folder)
            print(StillProbe.line(id: id, sha256: hex))
        }
    }
}
#endif
