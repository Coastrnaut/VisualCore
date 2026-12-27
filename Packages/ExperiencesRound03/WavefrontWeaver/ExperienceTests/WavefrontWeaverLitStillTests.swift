// WavefrontWeaverLitStillTests — feature R03-G18-05 T-R03G1805-008, 012, 016, 020, 024 (agent D) (US1, US2, US3, US4,
// US5; SC-R03G1805-002, 005, 006, 007, 008; contracts/look.md; analyze A24, A32). Real GL frames of the lit weaver.
//
// Measuring draws are 512 × 512 and never stored; stored stills are 256 × 256. A class is measured over the pixels
// where it is seen: `WeaveSceneMap` is a CPU depth buffer of the opaque parts (`ProjectedCoverage` has no depth test)
// that keeps the class of the nearest triangle, given by the twin's `WeaveShading.partClass`; a pixel counts only
// when leaving that class's program out of the frame changes it, which drops the edge pixels on which CPU and GPU
// coverage disagree. Classes drawn before the shells (bed, rocks, source pieces) are read on the frame without the
// shells program (`drawOrderForTesting`, analyze A24); marks and beads on the full frame; the shells on the full
// frame, where the shells program changes the pixel, outside marks and beads.
//   - classOrderHolds, marksAndBeadsAreNeverVeiled, crossingShellsAreDrawnOnce, startChecksShowTheirClasses,
//     glowBandAndFarBackdrop, reduceFlashingHalvesTheBand, tierThreeHasNoBand, tiersKeepTheirLook, litStills,
//     replayReachesTheStills.
// `litStills` writes only when `RegressionFixtures.stillsFolder` (`VC_WRITE_STILLS`) names a folder, and prints the
// `SHA256SUMS` lines. Its static helpers serve the safety suite too. Every host is destroyed with no leaked GPU object.
// Runs only on the iOS simulators. Explicit types, plain loops; no clock, no random source, no wall-clock assertion.
#if os(iOS)
import Foundation
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
import WavefrontWeaverCore
import WavefrontWeaverScene
import XCTest
@testable import WavefrontWeaverExperience

/// The nearest opaque surface of every pixel of a square frame, rows top down (see the file header).
struct WeaveSceneMap: Sendable {
    /// The frame's edge in pixels.
    let size: Int
    /// The `WeavePartClass` raw value of the nearest opaque triangle, −1 where only shells or the backdrop show.
    private(set) var classes: [Int]
    /// The index in `snapshot.parts` of the nearest opaque triangle, −1 for none.
    private(set) var slots: [Int]
    /// The depth of the nearest opaque triangle (−1 near … 1 far).
    private var depths: [Double]

    /// The map of the opaque parts of `snapshot`, coded as the drawing codes them, under `viewProjection`.
    init(_ snapshot: WavefrontSceneSnapshot, level: WavefrontWeaverLevel, states: WeaveStateUniforms,
         viewProjection: Mat4, size: Int) {
        self.size = size
        classes = [Int](repeating: -1, count: size * size)
        slots = [Int](repeating: -1, count: size * size)
        depths = [Double](repeating: 2, count: size * size)
        for (slot, part) in snapshot.parts.enumerated() where part.kind != .shells {
            let drawn: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: snapshot,
                                                                                    level: level)
            add(drawn.mesh, slot: slot, viewProjection: viewProjection) { (code: Int, centre: Vec3) -> Int in
                let cell: GridPoint = WeaveShading.cell(at: centre, size: level.latticeSize)
                return WeaveShading.partClass(kind: part.kind, index: part.index, code: code, cell: cell,
                                              states: states, coded: drawn.reason == nil).rawValue
            }
        }
    }

    /// Rasterises `mesh`; `classOf` gives the class of a triangle from its first vertex's code and its centroid.
    private mutating func add(_ mesh: Mesh, slot: Int, viewProjection: Mat4, classOf: (Int, Vec3) -> Int) {
        var projected: [Vec3] = []
        var valid: [Bool] = []
        projected.reserveCapacity(mesh.positions.count)
        valid.reserveCapacity(mesh.positions.count)
        let scale: Double = Double(size)
        for position in mesh.positions {
            let clip: Vec4 = viewProjection * Vec4(position, 1)
            let ok: Bool = clip.w > 1e-9
            let w: Double = ok ? clip.w : 1
            projected.append(Vec3((clip.x / w * 0.5 + 0.5) * scale, (0.5 - clip.y / w * 0.5) * scale, clip.z / w))
            valid.append(ok)
        }
        for t in 0..<mesh.triangleCount {
            let ia: Int = Int(mesh.indices[t * 3])
            let ib: Int = Int(mesh.indices[t * 3 + 1])
            let ic: Int = Int(mesh.indices[t * 3 + 2])
            guard valid[ia], valid[ib], valid[ic] else { continue }
            let a: Vec3 = projected[ia]
            let b: Vec3 = projected[ib]
            let c: Vec3 = projected[ic]
            let area: Double = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
            guard abs(area) > 1e-12 else { continue }
            let x0: Int = Int(max(0, min(a.x, min(b.x, c.x)).rounded(.down)))
            let x1: Int = Int(min(scale - 1, max(a.x, max(b.x, c.x)).rounded(.up)))
            let y0: Int = Int(max(0, min(a.y, min(b.y, c.y)).rounded(.down)))
            let y1: Int = Int(min(scale - 1, max(a.y, max(b.y, c.y)).rounded(.up)))
            guard x0 <= x1, y0 <= y1 else { continue }
            var known: Int?
            for y in y0...y1 {
                let py: Double = Double(y) + 0.5
                for x in x0...x1 {
                    let px: Double = Double(x) + 0.5
                    let wa: Double = ((b.x - px) * (c.y - py) - (b.y - py) * (c.x - px)) / area
                    let wb: Double = ((c.x - px) * (a.y - py) - (c.y - py) * (a.x - px)) / area
                    let wc: Double = 1 - wa - wb
                    guard wa >= 0, wb >= 0, wc >= 0 else { continue }
                    let z: Double = wa * a.z + wb * b.z + wc * c.z
                    let p: Int = y * size + x
                    guard z < depths[p] else { continue }
                    let value: Int
                    if let known {
                        value = known
                    } else {
                        let sum: Vec3 = mesh.positions[ia] + mesh.positions[ib] + mesh.positions[ic]
                        let u: Double = mesh.uvs.count > ia ? mesh.uvs[ia].x : 0
                        value = classOf(VertexCode.code(uvx: u, scale: WeavePartCodes.scale), sum / 3)
                        known = value
                    }
                    depths[p] = z
                    classes[p] = value
                    slots[p] = slot
                }
            }
        }
    }

    /// The pixels whose nearest opaque class is one of `wanted`.
    func mask(_ wanted: [WeavePartClass]) -> ProjectedCoverage {
        var raw: Set<Int> = []
        for partClass in wanted { raw.insert(partClass.rawValue) }
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for p in 0..<cells.count where raw.contains(classes[p]) { cells[p] = true }
        return ProjectedCoverage(size: size, cells: cells)
    }
}

@MainActor
final class WavefrontWeaverLitStillTests: XCTestCase {
    /// The stored still's edge in pixels.
    static let size: Int = 256
    /// The measuring edge in pixels (A5).
    static let measureSize: Int = 512
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["ww-001", "ww-021", "ww-041", "ww-061", "ww-081"]
    /// The model's band gains of `stillIDs` at 512 px (printed, not asserted).
    static let modelGains: [Double] = [0.051258, 0.042705, 0.029149, 0.038557, 0.035522]
    /// The level with the most sources of the still scenes, drawn at every tier.
    static let largestID: String = "ww-081"
    /// The level whose shells cross the most (research D11).
    static let crossingID: String = "ww-084"
    /// A class with fewer measured pixels is skipped.
    static let leastPixels: Int = 4
    /// The least band gain from the glow, and the largest band change without one.
    static let bandGain: Double = 0.02
    static let bandUnchanged: Double = 0.005
    /// The band width outside the emitting silhouettes and the distance of the far backdrop, in pixels.
    static let bandRadius: Int = 4
    static let farRadius: Int = 16
    /// The largest mean luminance of the far backdrop.
    static let farLimit: Double = 0.05
    /// The Reduce Flashing band gain ratio's bounds.
    static let reducedLow: Double = 0.3
    static let reducedHigh: Double = 0.7
    /// The allowed encoded distance of a start check from the twin's range.
    static let startTolerance: Double = 2.0 / 255
    /// One 8-bit step, the rounding of a stored byte.
    static let byteStep: Double = 1.0 / 255

    /// The frames of one scene: whole, without the shells, the backdrop alone, and the frame without the shells and
    /// without one more program (by its raw value).
    struct SceneFrames {
        let full: StillImage
        let bare: StillImage
        let back: StillImage
        let without: [Int: StillImage]
    }

    /// One measured scene: its CPU side and its frames before the glow.
    struct SceneMeasure {
        let entry: WeaveCurriculumEntry
        let snapshot: WavefrontSceneSnapshot
        let states: WeaveStateUniforms
        let map: WeaveSceneMap
        /// The coverage of every shells part (no depth test; only ever cut down by `shellPixels(_:)`).
        let shells: ProjectedCoverage
        /// The coverage of every part.
        let parts: ProjectedCoverage
        let frames: SceneFrames
        /// "ww-081", or "ww-081-t2" at tier 2.
        let label: String
    }

    // MARK: - Helpers (also used by the safety suite)

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: WavefrontWeaverCurriculum) throws -> WeaveCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id { return candidate }
        XCTFail("no curriculum entry \(id)")
        throw MissingWavefrontLevel(id: id)
    }

    /// The entry with level id `id` of the shipped curriculum.
    static func entry(_ id: String) throws -> WeaveCurriculumEntry {
        try entry(id, in: try WavefrontWeaverCurriculum.load())
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> WeaveLook { try WeaveLookTable.standard.look(tier: tier) }

    /// The look of `tier` with the pulse, chase and rhythm amplitudes 0 (SC-002); `pulse` keeps the shells' pulse.
    static func steadyLook(_ tier: Int, pulse: Bool = false) throws -> WeaveLook {
        let l: WeaveLook = try look(tier)
        return try WeaveLook(tier: l.tier, light: l.light, shellAlpha: l.shellAlpha, alphaFloor: l.alphaFloor,
                             shellHueShare: l.shellHueShare, shellGlow: l.shellGlow, shellRim: l.shellRim,
                             nodeCore: l.nodeCore, ringCore: l.ringCore, ringDim: l.ringDim, oscCore: l.oscCore,
                             handCore: l.handCore, bodyTint: l.bodyTint, warnTint: l.warnTint,
                             pulseLength: l.pulseLength, pulseAmplitude: pulse ? l.pulseAmplitude : 0,
                             chaseAmplitude: 0, rhythmAmplitude: 0,
                             beatPeriod: l.beatPeriod, backdrops: l.backdrops, glow: l.glow)
    }

    /// The states of `snapshot` with the entry's palette and variety.
    static func states(_ entry: WeaveCurriculumEntry, _ snapshot: WavefrontSceneSnapshot) -> WeaveStateUniforms {
        WeaveStateUniforms(snapshot: snapshot, level: entry.level, palette: WeavePalette(name: entry.palette),
                           variety: WeaveVariety(entry: entry))
    }

    /// The lit drawing of `entry` at `state` with `look`, the entry's palette and variety, at beat 0.
    static func drawing(_ entry: WeaveCurriculumEntry, state: WeaveState,
                        look: WeaveLook) throws -> WavefrontWeaverLitDrawing {
        let made: WavefrontWeaverLitDrawing = try WavefrontWeaverLitDrawing(
            level: entry.level, state: state, look: look, palette: WeavePalette(name: entry.palette),
            variety: WeaveVariety(entry: entry))
        made.setBeat(0)
        return made
    }

    /// The final render's scene of `entry` at `state` and `tier`, and its lit drawing, at beat 0.
    static func finalScene(_ entry: WeaveCurriculumEntry, state: WeaveState, tier: Int,
                           reduceFlashing: Bool = false) throws
        -> (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) {
        let scene: EffectScene = try WavefrontWeaverLitDrawing.effectScene(
            level: entry.level, state: state, look: try look(tier), palette: WeavePalette(name: entry.palette),
            variety: WeaveVariety(entry: entry), reduceFlashing: reduceFlashing)
        guard let drawing = WavefrontWeaverLitDrawing.litDrawing(of: scene) else {
            XCTFail("\(entry.level.id): the effect scene holds no lit drawing")
            throw MissingWavefrontLevel(id: entry.level.id)
        }
        drawing.setBeat(0)
        return (scene, drawing)
    }

    /// One final render (after the glow) of `entry` at `state`, `size` × `size`, on its own host.
    static func finalStill(_ entry: WeaveCurriculumEntry, state: WeaveState, tier: Int = 0, size: Int,
                           reduceFlashing: Bool = false) throws -> StillImage {
        let id: String = entry.level.id
        let final: (scene: EffectScene, drawing: WavefrontWeaverLitDrawing) = try finalScene(
            entry, state: state, tier: tier, reduceFlashing: reduceFlashing)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(final.scene.lastError, "\(id): \(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
        XCTAssertNil(final.drawing.fallbackReason, "\(id): \(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.drawing.codeReason, "\(id): \(final.drawing.codeReason ?? "")")
        XCTAssertEqual(final.scene.bypassEffects, tier == 3, "\(id): the glow runs exactly when the tier has one")
        if reduceFlashing {
            let order: [String] = final.scene.renderer?.lastOrder ?? []
            XCTAssertTrue(order.contains(GlowSetting.flashLimitPassID), "\(id): the limiter pass runs: \(order)")
        }
        finish(host, "\(id) final")
        return image
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost, _ label: String) {
        XCTAssertEqual(host.destroyCountingLeaks(), 0, "\(label): leaked GPU objects")
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: WavefrontSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = WavefrontWeaverSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The meshes of the parts of `snapshot`, all of them or the shells only.
    static func meshes(_ snapshot: WavefrontSceneSnapshot, shellsOnly: Bool = false) -> [Mesh] {
        var out: [Mesh] = []
        for part in snapshot.parts where !shellsOnly || part.kind == .shells { out.append(part.mesh) }
        return out
    }

    /// The class order of a frame without the programs `dropped`.
    static func order(without dropped: [WeaveProgram]) -> [Int] {
        var out: [Int] = []
        for program in WeaveProgram.drawOrder {
            var keep: Bool = true
            for other in dropped where other.rawValue == program { keep = false }
            if keep { out.append(program) }
        }
        return out
    }

    /// Draws the frames of `SceneFrames` with `drawing`, all on one host.
    static func frames(_ drawing: WavefrontWeaverLitDrawing, size: Int, label: String) throws -> SceneFrames {
        let host: RenderHost = try RenderHost(scene: drawing)
        drawing.drawOrderForTesting = nil
        let full: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        drawing.drawOrderForTesting = order(without: [.shells])
        let bare: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        drawing.drawOrderForTesting = [WeaveProgram.backdrop.rawValue]
        let back: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        var without: [Int: StillImage] = [:]
        let opaque: [WeaveProgram] = [.ground, .marks, .source, .nodes]
        for program in opaque {
            drawing.drawOrderForTesting = order(without: [.shells, program])
            without[program.rawValue] = try host.renderOffscreen(width: size, height: size, time: 0)
        }
        drawing.drawOrderForTesting = nil
        XCTAssertNil(drawing.fallbackReason, "\(label): \(drawing.fallbackReason ?? "")")
        XCTAssertNil(drawing.codeReason, "\(label): \(drawing.codeReason ?? "")")
        XCTAssertNil(drawing.sceneReason, "\(label): \(drawing.sceneReason ?? "")")
        XCTAssertNil(host.lastError, "\(label): \(String(describing: host.lastError))")
        finish(host, label)
        return SceneFrames(full: full, bare: bare, back: back, without: without)
    }

    /// Measures `entry` at `state` and the tier of `look`, before the glow, at 512 × 512 and beat 0.
    static func measure(_ entry: WeaveCurriculumEntry, state: WeaveState, look: WeaveLook) throws -> SceneMeasure {
        let id: String = entry.level.id
        let label: String = look.tier == 0 ? id : "\(id)-t\(look.tier)"
        let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(entry.level, state: state,
                                                                                        tier: look.tier)
        let states: WeaveStateUniforms = Self.states(entry, snapshot)
        let matrix: Mat4 = viewProjection(snapshot)
        let size: Int = measureSize
        let map: WeaveSceneMap = WeaveSceneMap(snapshot, level: entry.level, states: states, viewProjection: matrix,
                                               size: size)
        let shells: ProjectedCoverage = ProjectedCoverage.mask(meshes(snapshot, shellsOnly: true),
                                                               viewProjection: matrix, size: size)
        let parts: ProjectedCoverage = ProjectedCoverage.mask(meshes(snapshot), viewProjection: matrix, size: size)
        let made: WavefrontWeaverLitDrawing = try drawing(entry, state: state, look: look)
        let frames: SceneFrames = try Self.frames(made, size: size, label: label)
        return SceneMeasure(entry: entry, snapshot: snapshot, states: states, map: map, shells: shells, parts: parts,
                            frames: frames, label: label)
    }

    /// Whether pixel `p` has the same colour bytes in both frames.
    static func same(_ a: StillImage, _ b: StillImage, _ p: Int) -> Bool {
        let i: Int = p * 4
        return a.rgba[i] == b.rgba[i] && a.rgba[i + 1] == b.rgba[i + 1] && a.rgba[i + 2] == b.rgba[i + 2]
    }

    /// The program of an opaque class.
    static func program(of partClass: WeavePartClass) -> WeaveProgram {
        WavefrontWeaverLookParityTests.program(of: partClass)
    }

    /// The pixels where `partClass` (not the shell or the backdrop) is seen (see the file header).
    static func pixels(_ m: SceneMeasure, _ partClass: WeavePartClass) -> [Int] {
        guard let without = m.frames.without[program(of: partClass).rawValue] else { return [] }
        var out: [Int] = []
        for p in 0..<m.map.classes.count where m.map.classes[p] == partClass.rawValue {
            if !same(m.frames.bare, without, p) { out.append(p) }
        }
        return out
    }

    /// The pixels where a shell is seen outside marks and beads.
    static func shellPixels(_ m: SceneMeasure) -> [Int] {
        let front: [Bool] = m.map.mask([.ringLit, .ringBlaze, .ringDark, .frameQuiet, .frameBurning, .nodeBead,
                                        .nodeFault]).cells
        var out: [Int] = []
        for p in 0..<front.count where m.shells.cells[p] && !front[p] {
            if !same(m.frames.full, m.frames.bare, p) { out.append(p) }
        }
        return out
    }

    /// The mean linear luminance of `frame` over `pixels` (0 for none).
    static func mean(_ frame: StillImage, _ pixels: [Int]) -> Double {
        var sum: Double = 0
        for p in pixels { sum += FlashCounter.linearLuminance(rgba: frame.rgba, offset: p * 4) }
        return pixels.isEmpty ? 0 : sum / Double(pixels.count)
    }

    /// The largest linear luminance of `frame` over `pixels` (0 for none).
    static func brightest(_ frame: StillImage, _ pixels: [Int]) -> Double {
        var worst: Double = 0
        for p in pixels { worst = max(worst, FlashCounter.linearLuminance(rgba: frame.rgba, offset: p * 4)) }
        return worst
    }

    /// The sRGB encoding of a grey linear luminance.
    static func encoded(_ value: Double) -> Double { LitShading.encode(SIMD3<Double>(repeating: value)).x }

    /// The frame on which `partClass` is read: marks, beads and shells on the full one, the rest without the shells.
    static func frame(_ m: SceneMeasure, _ partClass: WeavePartClass) -> StillImage {
        switch program(of: partClass) {
        case .marks, .nodes, .shells: return m.frames.full
        case .ground, .source, .backdrop: return m.frames.bare
        }
    }

    /// The ordered classes that the records say the scene holds.
    static func orderedClasses(_ m: SceneMeasure) -> [WeavePartClass] {
        var out: [WeavePartClass] = [.bed]
        var burning: Int = 0
        for state in m.snapshot.forbidden where state == .burning { burning += 1 }
        if m.snapshot.nodes.count > burning { out.append(.nodeBead) }
        if m.states.woven { out.append(.ringBlaze) }
        var facets: Int = 0
        for record in m.snapshot.shells {
            for count in record.facets { facets += count }
        }
        if facets > 0 { out.append(.shell) }
        return out
    }

    /// Prints and checks SC-002's order on `m`.
    static func checkOrder(_ m: SceneMeasure) {
        var means: [Int: Double] = [:]
        for partClass in WeavePartClass.allCases where partClass != .backdrop {
            let cells: [Int] = partClass == .shell ? shellPixels(m) : pixels(m, partClass)
            guard cells.count >= leastPixels else {
                print("PROBE lit-order \(m.label) \(partClass) skipped \(cells.count)")
                continue
            }
            let value: Double = mean(frame(m, partClass), cells)
            means[partClass.rawValue] = value
            print("PROBE lit-order \(m.label) \(partClass) \(String(format: "%.6f", value)) \(cells.count)")
            if partClass == .bed {
                XCTAssertGreaterThan(value, 0, "\(m.label): the bed is black")
            } else {
                let behind: Double = mean(m.frames.back, cells)
                XCTAssertGreaterThan(value, behind, "\(m.label): \(partClass) \(value) ≤ backdrop \(behind)")
            }
        }
        for partClass in orderedClasses(m) {
            XCTAssertNotNil(means[partClass.rawValue], "\(m.label): the scene holds \(partClass) but it was skipped")
        }
        let pairs: [(high: WeavePartClass, low: WeavePartClass)] = [
            (high: .nodeBead, low: .shell), (high: .ringBlaze, low: .shell), (high: .shell, low: .bed),
        ]
        for pair in pairs {
            guard let high = means[pair.high.rawValue], let low = means[pair.low.rawValue] else { continue }
            XCTAssertGreaterThan(high, low, "\(m.label): \(pair.high) \(high) ≤ \(pair.low) \(low)")
        }
    }

    /// The glow's effect on `entry`'s target at `tier`: the band gain outside the seen beads' and woven rings'
    /// silhouettes and the far backdrop's mean luminance, at 512 px and beat 0.
    static func glowBand(_ entry: WeaveCurriculumEntry, tier: Int, plain: StillImage,
                         glowing: StillImage) throws -> GlowBandStatistic {
        let snapshot: WavefrontSceneSnapshot = try WavefrontWeaverSceneCompiler.compile(
            entry.level, state: entry.target, tier: tier)
        let matrix: Mat4 = viewProjection(snapshot)
        let size: Int = measureSize
        let map: WeaveSceneMap = WeaveSceneMap(snapshot, level: entry.level, states: states(entry, snapshot),
                                               viewProjection: matrix, size: size)
        let source: ProjectedCoverage = map.mask([.nodeBead, .ringBlaze])
        XCTAssertGreaterThan(source.count, 0, "\(entry.level.id): no emitting silhouette")
        let parts: ProjectedCoverage = ProjectedCoverage.mask(meshes(snapshot), viewProjection: matrix, size: size)
        let with: (Int) -> Double = { (p: Int) -> Double in
            FlashCounter.linearLuminance(rgba: glowing.rgba, offset: p * 4)
        }
        let unlit: (Int) -> Double = { (p: Int) -> Double in
            FlashCounter.linearLuminance(rgba: plain.rgba, offset: p * 4)
        }
        let band: GlowBandStatistic = ProjectedCoverage.glowBand(source: source, parts: source, bandRadius: bandRadius,
                                                                 farRadius: farRadius, glowing: with, plain: unlit)
        let far: GlowBandStatistic = ProjectedCoverage.glowBand(source: source, parts: parts, bandRadius: bandRadius,
                                                                farRadius: farRadius, glowing: with, plain: unlit)
        XCTAssertGreaterThan(band.band, 0, "\(entry.level.id): the band holds no pixel")
        return GlowBandStatistic(gain: band.gain, band: band.band, far: far.far, farCount: far.farCount)
    }

    /// The frame of `entry`'s target before the glow at `tier` and `size` × `size`, on its own host.
    static func plainStill(_ entry: WeaveCurriculumEntry, tier: Int, size: Int) throws -> StillImage {
        let id: String = entry.level.id
        let made: WavefrontWeaverLitDrawing = try drawing(entry, state: entry.target, look: try look(tier))
        let host: RenderHost = try RenderHost(scene: made)
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        XCTAssertNil(made.fallbackReason, "\(id): \(made.fallbackReason ?? "")")
        XCTAssertNil(host.lastError, "\(id): \(String(describing: host.lastError))")
        finish(host, "\(id) plain")
        return image
    }

    // MARK: - T-R03G1805-008 order

    func testClassOrderHolds() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        for id in Self.stillIDs {
            let entry: WeaveCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: SceneMeasure = try Self.measure(entry, state: entry.target, look: try Self.steadyLook(0))
            XCTAssertTrue(m.states.woven, "\(id): the target weaves the contour")
            Self.checkOrder(m)
        }
    }

    func testMarksAndBeadsAreNeverVeiled() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let front: [WeavePartClass] = [.ringLit, .ringBlaze, .ringDark, .frameQuiet, .frameBurning, .nodeBead,
                                       .nodeFault]
        for id in Self.stillIDs {
            let entry: WeaveCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: SceneMeasure = try Self.measure(entry, state: entry.target, look: try Self.look(0))
            var compared: Int = 0
            var crossed: Int = 0
            var veiled: Int = 0
            for partClass in front {
                for p in Self.pixels(m, partClass) {
                    compared += 1
                    if m.shells.cells[p] { crossed += 1 }
                    if !Self.same(m.frames.full, m.frames.bare, p) { veiled += 1 }
                }
            }
            print("PROBE unveiled \(id) compared \(compared) crossed \(crossed) veiled \(veiled)")
            XCTAssertGreaterThan(compared, 0, "\(id): no mark or bead pixel")
            XCTAssertGreaterThan(Self.shellPixels(m).count, 0, "\(id): the shells show nowhere")
            XCTAssertEqual(veiled, 0, "\(id): a shell veils \(veiled) mark or bead pixels")
        }
    }

    // MARK: - T-R03G1805-012 crossing shells

    func testCrossingShellsAreDrawnOnce() throws {
        let entry: WeaveCurriculumEntry = try Self.entry(Self.crossingID)
        let m: SceneMeasure = try Self.measure(entry, state: entry.target, look: try Self.look(0))
        let matrix: Mat4 = Self.viewProjection(m.snapshot)
        var layers: [Int] = [Int](repeating: 0, count: Self.measureSize * Self.measureSize)
        for part in m.snapshot.parts where part.kind == .shells {
            let drawn: (mesh: Mesh, reason: WeaveLookError?) = WeavePartCodes.coded(part, snapshot: m.snapshot,
                                                                                    level: entry.level)
            XCTAssertNil(drawn.reason, "\(entry.level.id): shells \(part.index) are coded")
            var byCode: [Int: [Int]] = [:]
            for t in 0..<drawn.mesh.triangleCount {
                let u: Double = drawn.mesh.uvs[Int(drawn.mesh.indices[t * 3])].x
                byCode[VertexCode.code(uvx: u, scale: WeavePartCodes.scale), default: []].append(t)
            }
            for code in byCode.keys.sorted() {
                let shell: Mesh = drawn.mesh.subMesh(triangles: byCode[code] ?? [])
                let cover: ProjectedCoverage = ProjectedCoverage.mask([shell], viewProjection: matrix,
                                                                      size: Self.measureSize)
                for p in 0..<layers.count where cover.cells[p] { layers[p] += 1 }
            }
        }
        var nested: [Int] = []
        for p in Self.shellPixels(m) where layers[p] >= 2 { nested.append(p) }
        let mean: Double = Self.mean(m.frames.full, nested)
        print("PROBE nested-shells \(entry.level.id) \(String(format: "%.6f", mean)) \(nested.count)")
        XCTAssertGreaterThan(nested.count, 0, "\(entry.level.id): no pixel under two shells")
    }

    // MARK: - T-R03G1805-016 start checks

    /// The encoded luminance range of `partClass` in the twin over normals that face the viewer.
    static func twinRange(_ partClass: WeavePartClass, _ m: SceneMeasure,
                          look: WeaveLook) -> (low: Double, high: Double) {
        let toEye: Vec3 = (WavefrontWeaverSceneCompiler.camera(m.snapshot).eye - m.snapshot.boundsCentre).normalized
        let viewer: SIMD3<Double> = SIMD3<Double>(toEye.x, toEye.y, toEye.z)
        var low: Double = Double.infinity
        var high: Double = 0
        for i in 0...32 {
            let polar: Double = Double.pi * Double(i) / 32
            for j in 0..<64 {
                let around: Double = 2 * Double.pi * Double(j) / 64
                let normal: SIMD3<Double> = SIMD3<Double>(sin(polar) * cos(around), cos(polar),
                                                          sin(polar) * sin(around))
                let facing: SIMD3<Double> = normal * viewer
                guard facing.x + facing.y + facing.z > 0 else { continue }
                let linear: SIMD3<Double> = WeaveShading.colour(partClass, normal: normal, toViewer: viewer, look: look,
                                                                variety: m.states.variety, source: 0, v: 0, gain: 1)
                let value: Double = encoded(LitShading.luminance(LitShading.fitted(linear)))
                low = min(low, value)
                high = max(high, value)
            }
        }
        return (low, high)
    }

    func testStartChecksShowTheirClasses() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let look: WeaveLook = try Self.steadyLook(0)
        let checks: [(id: String, classes: [WeavePartClass])] = [
            (id: "ww-058", classes: [.ringLit, .frameQuiet, .frameBurning, .nodeFault]),
            (id: "ww-002", classes: [.ringLit, .ringDark]),
        ]
        let model: [Int: String] = [
            WeavePartClass.ringLit.rawValue: "0.250000", WeavePartClass.ringDark.rawValue: "0.070000",
            WeavePartClass.frameQuiet.rawValue: "0.039914", WeavePartClass.frameBurning.rawValue: "0.171829",
            WeavePartClass.nodeFault.rawValue: "0.200800",
        ]
        for check in checks {
            let entry: WeaveCurriculumEntry = try Self.entry(check.id, in: curriculum)
            let m: SceneMeasure = try Self.measure(entry, state: entry.level.startState, look: look)
            XCTAssertFalse(m.states.woven, "\(check.id): the start is not woven")
            for partClass in check.classes {
                let cells: [Int] = Self.pixels(m, partClass)
                guard cells.count >= Self.leastPixels else {
                    print("PROBE lit-start \(check.id) \(partClass) skipped \(cells.count)")
                    XCTFail("\(check.id): \(partClass) has \(cells.count) measured pixels")
                    continue
                }
                let mean: Double = Self.mean(m.frames.full, cells)
                let most: Double = Self.brightest(m.frames.full, cells)
                print("PROBE lit-start \(check.id) \(partClass) \(String(format: "%.6f", mean)) \(cells.count) "
                      + "model \(model[partClass.rawValue] ?? "none")")
                let range: (low: Double, high: Double) = Self.twinRange(partClass, m, look: look)
                let value: Double = Self.encoded(mean)
                XCTAssertGreaterThanOrEqual(value, range.low - Self.startTolerance,
                                            "\(check.id): \(partClass) too dark")
                XCTAssertLessThanOrEqual(value, range.high + Self.startTolerance,
                                         "\(check.id): \(partClass) too bright")
                let dark: Bool = partClass == .ringDark || partClass == .frameQuiet
                let cap: Double = dark ? WeaveShading.metalCap : WeaveShading.cap
                XCTAssertLessThanOrEqual(Self.encoded(most), Self.encoded(cap) + Self.byteStep,
                                         "\(check.id): \(partClass) reaches \(most), above its cap \(cap)")
            }
        }
    }

    // MARK: - T-R03G1805-020 band

    func testGlowBandAndFarBackdrop() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        for (position, id) in Self.stillIDs.enumerated() {
            let entry: WeaveCurriculumEntry = try Self.entry(id, in: curriculum)
            let plain: StillImage = try Self.plainStill(entry, tier: 0, size: Self.measureSize)
            let glowing: StillImage = try Self.finalStill(entry, state: entry.target, size: Self.measureSize)
            let stats: GlowBandStatistic = try Self.glowBand(entry, tier: 0, plain: plain, glowing: glowing)
            print("PROBE glow-band \(id) \(String(format: "%.6f", stats.gain))")
            print("PROBE glow-band-model \(id) \(Self.modelGains[position])")
            print("PROBE glow-backdrop \(id) \(String(format: "%.6f", stats.far)) \(stats.farCount)")
            XCTAssertGreaterThanOrEqual(stats.gain, Self.bandGain, "\(id): band gain \(stats.gain)")
            XCTAssertGreaterThan(stats.farCount, 0, "\(id): no backdrop farther than \(Self.farRadius) px")
            XCTAssertLessThan(stats.far, Self.farLimit, "\(id): far backdrop luminance \(stats.far)")
        }
    }

    func testReduceFlashingHalvesTheBand() throws {
        let entry: WeaveCurriculumEntry = try Self.entry(Self.largestID)
        let size: Int = Self.measureSize
        let plain: StillImage = try Self.plainStill(entry, tier: 0, size: size)
        let full: StillImage = try Self.finalStill(entry, state: entry.target, size: size)
        let reduced: StillImage = try Self.finalStill(entry, state: entry.target, size: size, reduceFlashing: true)
        let base: Double = try Self.glowBand(entry, tier: 0, plain: plain, glowing: full).gain
        let gain: Double = try Self.glowBand(entry, tier: 0, plain: plain, glowing: reduced).gain
        let ratio: Double = base > 0 ? gain / base : 0
        print("PROBE reduce-flashing \(entry.level.id) \(String(format: "%.4f", ratio))")
        XCTAssertGreaterThanOrEqual(ratio, Self.reducedLow, "band gain ratio \(ratio) with Reduce Flashing")
        XCTAssertLessThanOrEqual(ratio, Self.reducedHigh, "band gain ratio \(ratio) with Reduce Flashing")
    }

    func testTierThreeHasNoBand() throws {
        let entry: WeaveCurriculumEntry = try Self.entry(Self.largestID)
        let plain: StillImage = try Self.plainStill(entry, tier: 3, size: Self.measureSize)
        let final: StillImage = try Self.finalStill(entry, state: entry.target, tier: 3, size: Self.measureSize)
        let gain: Double = try Self.glowBand(entry, tier: 3, plain: plain, glowing: final).gain
        print("PROBE glow-band \(entry.level.id)-t3 \(String(format: "%.6f", gain))")
        XCTAssertLessThan(abs(gain), Self.bandUnchanged, "tier 3: the band changed by \(gain)")
    }

    // MARK: - T-R03G1805-024 tiers, stills, replay

    func testTiersKeepTheirLook() throws {
        let entry: WeaveCurriculumEntry = try Self.entry(Self.largestID)
        for tier in 0...3 {
            let m: SceneMeasure = try Self.measure(entry, state: entry.target, look: try Self.steadyLook(tier))
            Self.checkOrder(m)
        }
    }

    func testLitStills() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let runtime: String = UIDevice.current.systemVersion
        var sums: [String] = []
        for id in Self.stillIDs {
            let entry: WeaveCurriculumEntry = try Self.entry(id, in: curriculum)
            let image: StillImage = try Self.finalStill(entry, state: entry.target, size: Self.size)
            XCTAssertGreaterThan(StillProbe.litPixels(image), 0, "\(id): an empty still")
            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(id: "\(id) \(runtime)", sha256: hex))
            sums.append("\(hex)  \(id).png")
        }
        let crossing: WeaveCurriculumEntry = try Self.entry(Self.crossingID, in: curriculum)
        let nested: StillImage = try Self.plainStill(crossing, tier: 0, size: Self.measureSize)
        let hex: String = try StillProbe.record(nested, id: Self.crossingID, folder: folder)
        print("PROBE lit-crossing \(Self.crossingID) \(runtime) sha256=\(hex)")
        sums.append("\(hex)  \(Self.crossingID).png")
        for line in sums { print(line) }
    }

    func testReplayReachesTheStills() throws {
        let curriculum: WavefrontWeaverCurriculum = try WavefrontWeaverCurriculum.load()
        for id in Self.stillIDs {
            let entry: WeaveCurriculumEntry = try Self.entry(id, in: curriculum)
            let witness: WeaveWitness = WeaveWitness(target: entry.target, moves: entry.moves,
                                                     solutionCount: entry.solutionCount, searchWork: entry.work,
                                                     states: 0, contrast: entry.contrast, certificate: nil,
                                                     contradictsFlag: false)
            var play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: entry.level)
            for action in WavefrontWeaverReplay.actions(for: witness, in: entry.level) {
                if case .failure(let rejected) = play.apply(action) {
                    XCTFail("\(id): \(action) refused: \(rejected.reason)")
                }
            }
            XCTAssertEqual(play.state, entry.target, "\(id): the replay reaches the stored target")
            XCTAssertEqual(play.outcome, .solved, "\(id): the replay ends solved")
            let stored: String = try StillProbe.record(
                try Self.finalStill(entry, state: entry.target, size: Self.size), id: id, folder: nil)
            let replayed: String = try StillProbe.record(
                try Self.finalStill(entry, state: play.state, size: Self.size), id: id, folder: nil)
            print("PROBE replay-still \(id) sha256=\(replayed)")
            XCTAssertEqual(replayed, stored, "\(id): the replayed still has the stored target's digest")
        }
    }
}
#endif
