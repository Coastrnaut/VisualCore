// HarmonicArchipelagoLitStillTests — feature R03-G04-05 T-R03G0405-020, T-R03G0405-023, T-R03G0405-024 (agent F)
// (FR-R03G0405-002, 004, 005, 007, 008, 010, 011, 012; SC-R03G0405-002, 005, 006, 007, 008; US1 AC1, US2 AC3, US3,
// US4, US5; research D4, D8, D9; contracts/look.md). Real GL frames of the lit, glowing archipelago.
//
// Per research D9 a level is measured with two draws on one host at one size: (1) `HarmonicArchipelagoLitDrawing`
// alone (no glow) and (2) `HarmonicArchipelagoLitDrawing.effectScene` with the tier's glow, both at the target
// setting and beat 0 (tick 0). The part masks are the shared `ProjectedCoverage` of each part class's meshes of the
// compiled snapshot (tick 0, the drawn tier) under `projection(aspect: 1) · view()` of
// `HarmonicArchipelagoSceneCompiler.camera` (rows top down, like `StillImage`). A class's measured pixels are the
// pixels covered by that class only (each membrane is its own layer, so no other membrane or class projects there and
// depth order cannot mislabel them), eroded by 1 px (edge rasterisation). Every membrane is held at a target setting
// (`ArchipelagoMembraneStates`), checked first.
//   - glowBandAndDarkBackground (T-020; SC-005): ha-001, ha-021, ha-041, ha-061 and ha-081 at tier 0,
//     1,290 × 1,290 px (the phone width): the 4-px band outside the held membranes' silhouettes (dilation minus every
//     part) gains ≥ 0.02 mean linear luminance from (1) to (2); background farther than 16 px from every part stays
//     below 0.05 in (2). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-020; SC-006; research D8, D9): 420 consecutive beats (one period) of ha-081 at tier 0,
//     128 × 128 px; every 8 × 8 region's mean linear luminance shows at most 3 flashes (pairs of opposing swings
//     ≥ 0.1 whose darker state is below 0.8) in every 60-frame window. Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-020; SC-006): ha-081 with Reduce Flashing has no `lastError`, runs the
//     glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain. Prints `PROBE reduce-flashing`.
//   - reduceMotionHoldsTheBeat (T-020; SC-006; FR-005): with Reduce Motion the frames at frame indices 0 and 137 are
//     byte-equal; without it beat 137 changes the frame. Prints `PROBE held-beat`.
//   - tiersKeepTheClassOrder (T-023): ha-081 at tiers 0 … 3 keeps SC-002's class order; tier 3's band changes by
//     < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-023): tier steps 0 → 2 → 3 → 0 rebuild exactly the parts whose coloured
//     mesh the detail tier changed (or, past the shared retire bound, every part once), recompile no program and
//     keep `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched, fallbackDrawsTheUnlitScene, wrongMembraneMeshSetsTheInterferenceReason,
//     lifecycleRedrawsTheFirstFrame, stateChangeRebuildsOnlyChangedMeshes, tickStepRebuildsOnlyMembranes (T-023;
//     SC-007; FR-004, FR-010, FR-011): a membrane state change alone is uniforms only, so a setting change rebuilds
//     exactly the parts whose coloured mesh changed; a tick step rebuilds only membranes.
//   - litStillsShowTheLook (T-024; SC-002, SC-008): the five levels at tier 0, target setting, beat 0, 512 × 512 px;
//     mean luminance held membrane > island > stone > storm > background (absent classes skipped), and every held
//     membrane with at least 60 measured pixels has a brighter highest-lift third than lowest-lift third (each pixel
//     takes the lift of the ring whose projected centre is nearest; membranes with fewer pixels, or whose thirds
//     share one lift, are skipped and counted); each still prints `PROBE lit-still <id> sha256=<hex>` of its PNG
//     bytes and, when `VC_WRITE_STILLS` names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written
//     there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

@Suite(.serialized) @MainActor struct HarmonicArchipelagoLitStillTests {
    /// The still edge in pixels (research D9).
    static let size: Int = 512
    /// The edge of the tier, lifecycle and rebuild frames in pixels (short runs; nothing there is evidence imagery).
    static let workSize: Int = 256
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The beats of the flash test: one full beat period (420 frames, 7 s at 60 frames per second).
    static let flashBeats: Int = 420
    /// The flash-count window: 60 frames (1 s).
    static let flashWindow: Int = 60
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["ha-001", "ha-021", "ha-041", "ha-061", "ha-081"]
    /// The level drawn at every tier and animated for the flash count.
    static let largestID: String = "ha-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 137
    /// The beat of the tick-step test: tick 1 at the standard period 420.
    static let tickBeat: Int = 60
    /// A channel above this value is not black.
    static let blackThreshold: UInt8 = 8
    /// Membranes with fewer measured pixels are skipped and counted (SC-002).
    static let leastMembranePixels: Int = 60
    /// A checked membrane's visible lifts must span at least scale ÷ this divisor (10: a v spread of 0.2).
    static let leastLiftSpreadDivisor: Int = 10
    /// The view edge of the band measurement: the phone width (1,290 px).
    static let bandSize: Int = 1290
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the held membranes' silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far background, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far background.
    static let farLimit: Double = 0.05
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region in any 60-frame window.
    static let flashLimit: Int = 3

    /// The linear value of each sRGB-encoded byte (exact piecewise decode).
    static let decodeTable: [Double] = {
        var table: [Double] = []
        table.reserveCapacity(256)
        for byte in 0..<256 {
            let c: Double = Double(byte) / 255
            table.append(c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4))
        }
        return table
    }()

    /// The projected coverage of one scene at one size: per membrane, per class and of every part, with the measured
    /// (exclusive, 1-px eroded) pixels of each.
    struct SceneMasks {
        /// Every held membrane's full coverage.
        let heldMembranes: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Measured pixels of membrane b (only membrane b projects there), eroded by 1 px, by bridge index.
        let membraneOnly: [ProjectedCoverage]
        /// Measured pixels of the islands, stones and storm.
        let islandOnly: ProjectedCoverage
        let stoneOnly: ProjectedCoverage
        let stormOnly: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The two draws of one level and tier, with its masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: ArchipelagoCurriculumEntry
        let snapshot: ArchipelagoSceneSnapshot
        let held: [Bool]
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ArchipelagoCurriculum) throws -> ArchipelagoCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicArchipelagoSceneError.settings("missing level \(id)")
    }

    /// The compiled scene of `entry` at `settings` (its target when nil), `tick` and `tier`.
    static func scene(_ entry: ArchipelagoCurriculumEntry, settings: ArchipelagoSettings? = nil, tick: Int = 0,
                      tier: Int = 0) throws -> ArchipelagoSceneSnapshot {
        try HarmonicArchipelagoSceneCompiler.compile(entry.level, settings: settings ?? entry.target, tick: tick,
                                                     tier: tier)
    }

    /// The look of `tier` in the standard table.
    static func look(_ tier: Int) throws -> ArchipelagoLook {
        try ArchipelagoLookTable.standard.look(tier: tier)
    }

    /// The effect scene of `entry` at `settings` (its target when nil) and `tier`.
    static func effectScene(_ entry: ArchipelagoCurriculumEntry, settings: ArchipelagoSettings? = nil, tier: Int = 0,
                            reduceFlashing: Bool = false) throws -> EffectScene {
        let look: ArchipelagoLook = try Self.look(tier)
        return try HarmonicArchipelagoLitDrawing.effectScene(level: entry.level, settings: settings ?? entry.target,
                                                             look: look, reduceFlashing: reduceFlashing)
    }

    /// The lit drawing inside an effect scene.
    static func litDrawing(in scene: EffectScene) -> HarmonicArchipelagoLitDrawing? {
        scene.content as? HarmonicArchipelagoLitDrawing
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost, _ label: String) {
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "\(label): leaked GPU objects")
    }

    /// Whether the pixel at byte offset `offset` has a channel above the black threshold.
    static func lit(_ rgba: [UInt8], _ offset: Int) -> Bool {
        rgba[offset] > blackThreshold || rgba[offset + 1] > blackThreshold || rgba[offset + 2] > blackThreshold
    }

    /// Rec. 709 luminance of the decoded pixel at byte offset `offset`.
    static func luminance(_ rgba: [UInt8], _ offset: Int) -> Double {
        let r: Double = decodeTable[Int(rgba[offset])]
        let g: Double = decodeTable[Int(rgba[offset + 1])]
        let b: Double = decodeTable[Int(rgba[offset + 2])]
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    /// The count of pixels of `image` with a channel above the black threshold.
    static func litPixels(_ image: StillImage) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where lit(image.rgba, p * 4) {
            count += 1
        }
        return count
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: ArchipelagoSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = HarmonicArchipelagoSceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The held flag of every bridge at `settings` (the field's verdicts through `ArchipelagoMembraneStates`).
    static func held(_ level: HarmonicArchipelagoLevel, _ settings: ArchipelagoSettings) -> [Bool] {
        ArchipelagoMembraneStates(level: level, settings: settings).held
    }

    /// The masks of `snapshot` at `size` × `size` for `bridges` membranes with held flags `held` (see the header).
    static func masks(_ snapshot: ArchipelagoSceneSnapshot, bridges: Int, held: [Bool], size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var membraneMeshes: [[Mesh]] = [[Mesh]](repeating: [], count: bridges)
        var islandMeshes: [Mesh] = []
        var stoneMeshes: [Mesh] = []
        var stormMeshes: [Mesh] = []
        var allMeshes: [Mesh] = []
        for part in snapshot.parts {
            allMeshes.append(part.mesh)
            switch part.kind {
            case .membrane:
                if part.index >= 0 && part.index < bridges { membraneMeshes[part.index].append(part.mesh) }
            case .island:
                islandMeshes.append(part.mesh)
            case .stones:
                stoneMeshes.append(part.mesh)
            case .storm:
                stormMeshes.append(part.mesh)
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in membraneMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let membranes: [ProjectedCoverage] = layers
        let island: ProjectedCoverage = ProjectedCoverage.mask(islandMeshes, viewProjection: matrix, size: size)
        let stone: ProjectedCoverage = ProjectedCoverage.mask(stoneMeshes, viewProjection: matrix, size: size)
        let storm: ProjectedCoverage = ProjectedCoverage.mask(stormMeshes, viewProjection: matrix, size: size)
        layers.append(island)
        layers.append(stone)
        layers.append(storm)
        let count: Int = size * size
        var depth: [Int] = [Int](repeating: 0, count: count)
        for layer in layers {
            for p in 0..<count where layer.cells[p] { depth[p] += 1 }
        }
        /// The cells of `layer` that no other layer covers, eroded by 1 px.
        func only(_ layer: ProjectedCoverage) -> ProjectedCoverage {
            var cells: [Bool] = [Bool](repeating: false, count: count)
            for p in 0..<count { cells[p] = layer.cells[p] && depth[p] == 1 }
            return ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
        }
        var membraneOnly: [ProjectedCoverage] = []
        var heldUnion: [Bool] = [Bool](repeating: false, count: count)
        for (b, membrane) in membranes.enumerated() {
            membraneOnly.append(only(membrane))
            guard b < held.count, held[b] else { continue }
            for p in 0..<count where membrane.cells[p] { heldUnion[p] = true }
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(allMeshes, viewProjection: matrix, size: size)
        let near: ProjectedCoverage = parts.dilated(radius: 1)
        var background: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { background[p] = !near.cells[p] }
        return SceneMasks(heldMembranes: ProjectedCoverage(size: size, cells: heldUnion), parts: parts,
                          membraneOnly: membraneOnly, islandOnly: only(island), stoneOnly: only(stone),
                          stormOnly: only(storm), background: ProjectedCoverage(size: size, cells: background))
    }

    /// Draws `entry` at its target setting, beat 0 and `tier`: the lit drawing without glow and the effect scene with
    /// glow, both on one host at `size` × `size`, then the masks.
    static func measure(_ entry: ArchipelagoCurriculumEntry, tier: Int,
                        size: Int = HarmonicArchipelagoLitStillTests.size) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let snapshot: ArchipelagoSceneSnapshot = try scene(entry, tier: tier)
        let look: ArchipelagoLook = try Self.look(tier)
        let states: [Bool] = held(entry.level, entry.target)
        #expect(states.count == entry.level.bridges.count, "\(id): one state per bridge")
        for (b, isHeld) in states.enumerated() {
            #expect(isHeld, "\(id): membrane \(b) is not held at the target")
        }

        let drawing: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.interferenceReason == nil, "\(label): \(drawing.interferenceReason ?? "")")

        let glowing: EffectScene = try effectScene(entry, tier: tier)
        litDrawing(in: glowing)?.setBeat(0)
        host.replaceScene(glowing)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowing.lastError == nil, "\(label): \(String(describing: glowing.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(litDrawing(in: glowing)?.fallbackReason == nil, "\(label): the effect scene draws lit")
        #expect(litDrawing(in: glowing)?.interferenceReason == nil, "\(label): every membrane is coloured")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, snapshot: snapshot, held: states,
                          masks: masks(snapshot, bridges: entry.level.bridges.count, held: states, size: size),
                          withoutGlow: withoutGlow, withGlow: withGlow)
    }

    /// SC-002 luminance order on the lit frame before the glow pass (the glow's spill is SC-005's band; implement-log
    /// I6): held membrane > island > stone > storm > background, absent classes skipped (membranes, islands and
    /// background must be present). `glow` measures the glowing frame instead (diagnostics only).
    static func checkOrder(_ m: LitMeasure, glow: Bool = false) {
        let frame: StillImage = glow ? m.withGlow : m.withoutGlow
        let count: Int = m.masks.parts.cells.count
        var membraneCells: [Bool] = [Bool](repeating: false, count: count)
        for (b, membrane) in m.masks.membraneOnly.enumerated() where b < m.held.count && m.held[b] {
            for p in 0..<count where membrane.cells[p] { membraneCells[p] = true }
        }
        let names: [String] = ["membrane", "island", "stone", "storm", "background"]
        let layers: [[Bool]] = [membraneCells, m.masks.islandOnly.cells, m.masks.stoneOnly.cells,
                                m.masks.stormOnly.cells, m.masks.background.cells]
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier) glow=\(glow)"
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
        print(line)
        #expect(counts[0] > 0, "\(m.id): no held membrane pixel")
        #expect(counts[1] > 0, "\(m.id): no island pixel")
        #expect(counts[4] > 0, "\(m.id): no background pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// The pixel position (x right, y up, like the coverage rasteriser) of world point `point`, or nil behind the
    /// camera.
    static func projected(_ point: Vec3, matrix: Mat4, size: Int) -> (x: Double, y: Double)? {
        let clip: Vec4 = matrix * Vec4(point, 1)
        guard clip.w > 1e-9 else { return nil }
        let scale: Double = Double(size)
        return ((clip.x / clip.w * 0.5 + 0.5) * scale, (clip.y / clip.w * 0.5 + 0.5) * scale)
    }

    /// SC-002 crest and trough thirds (US2 AC3): for every held membrane with at least 60 measured pixels whose visible
    /// lifts span at least a tenth of the scale, each pixel takes the lift of the ring whose projected centre (the
    /// walkway sample) is nearest; the mean luminance of the highest-lift third must exceed that of the lowest-lift
    /// third. Returns the checked and skipped counts.
    @discardableResult
    static func checkThirds(_ m: LitMeasure, glow: Bool = true) -> (checked: Int, skipped: Int) {
        let frame: StillImage = glow ? m.withGlow : m.withoutGlow
        let level: HarmonicArchipelagoLevel = m.entry.level
        let size: Int = m.withGlow.width
        let matrix: Mat4 = viewProjection(m.snapshot)
        var checked: Int = 0
        var skipped: Int = 0
        var worstMargin: Double = Double.infinity
        let scale: Int = ArchipelagoInterference.scale(level, settings: m.entry.target)
        for b in 0..<level.bridges.count where b < m.held.count && m.held[b] && b < m.masks.membraneOnly.count {
            let samples: [GridPoint] = HarmonicArchipelagoField.samples(level, bridge: b, settings: m.entry.target,
                                                                        tick: 0)
            let lifts: [Int] = ArchipelagoInterference.lifts(level, bridge: b, settings: m.entry.target, tick: 0)
            #expect(lifts.count == samples.count, "\(m.id): membrane \(b) has one lift per ring")
            var centres: [(x: Double, y: Double, lift: Int)] = []
            for k in 0..<min(samples.count, lifts.count) {
                let world: Vec3 = HarmonicArchipelagoSceneCompiler.world(samples[k])
                guard let point = projected(world, matrix: matrix, size: size) else { continue }
                centres.append((point.x, point.y, lifts[k]))
            }
            var measured: [(lift: Int, luminance: Double)] = []
            let cells: [Bool] = m.masks.membraneOnly[b].cells
            for p in 0..<cells.count where cells[p] {
                let px: Double = Double(p % size) + 0.5
                let py: Double = Double(size - p / size) - 0.5
                var best: Double = Double.infinity
                var lift: Int = 0
                for centre in centres {
                    let dx: Double = centre.x - px
                    let dy: Double = centre.y - py
                    let d: Double = dx * dx + dy * dy
                    if d < best {
                        best = d
                        lift = centre.lift
                    }
                }
                measured.append((lift, luminance(frame.rgba, p * 4)))
            }
            guard measured.count >= leastMembranePixels, !centres.isEmpty else {
                skipped += 1
                continue
            }
            let ordered: [(lift: Int, luminance: Double)] = measured.sorted(by: Self.liftOrder)
            // A membrane whose visible pixels span less than a tenth of the scale (v spread < 0.2, implement-log I7)
            // has no measurable crest and trough: skipped and counted, like one with too few pixels.
            guard let lowest = ordered.first, let highest = ordered.last,
                  (highest.lift - lowest.lift) * leastLiftSpreadDivisor >= scale else {
                skipped += 1
                continue
            }
            let third: Int = ordered.count / 3
            let low: ArraySlice<(lift: Int, luminance: Double)> = ordered.prefix(third)
            let high: ArraySlice<(lift: Int, luminance: Double)> = ordered.suffix(third)
            guard let lowTop = low.last, let highBottom = high.first, highBottom.lift > lowTop.lift else {
                skipped += 1
                continue
            }
            var lowSum: Double = 0
            for pixel in low { lowSum += pixel.luminance }
            var highSum: Double = 0
            for pixel in high { highSum += pixel.luminance }
            let lowMean: Double = lowSum / Double(third)
            let highMean: Double = highSum / Double(third)
            worstMargin = min(worstMargin, highMean - lowMean)
            checked += 1
            #expect(highMean > lowMean,
                    "\(m.id): membrane \(b) crest third \(highMean) ≤ trough third \(lowMean) (\(measured.count) px)")
        }
        let margin: String = worstMargin.isFinite ? String(format: "%.5f", worstMargin) : "none"
        print("PROBE lit-thirds \(m.id) tier=\(m.tier) glow=\(glow) checked=\(checked) skipped=\(skipped) "
              + "worst=\(margin)")
        #expect(checked > 0, "\(m.id): no held membrane has \(leastMembranePixels) measured pixels and two lifts")
        return (checked, skipped)
    }

    /// Orders measured pixels by lift, then luminance (a total, deterministic order).
    static func liftOrder(_ a: (lift: Int, luminance: Double), _ b: (lift: Int, luminance: Double)) -> Bool {
        a.lift != b.lift ? a.lift < b.lift : a.luminance < b.luminance
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the held membranes' silhouettes that is no part), and the far
    /// background's mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowing: StillImage = withGlow ?? m.withGlow
        let count: Int = glowing.width * glowing.height
        let near: [Bool] = m.masks.heldMembranes.dilated(radius: bandRadius).cells
        let reach: [Bool] = m.masks.parts.dilated(radius: farRadius).cells
        let parts: [Bool] = m.masks.parts.cells
        var withSum: Double = 0
        var withoutSum: Double = 0
        var band: Int = 0
        var farSum: Double = 0
        var farCount: Int = 0
        for p in 0..<count {
            if near[p] && !parts[p] {
                withSum += luminance(glowing.rgba, p * 4)
                withoutSum += luminance(m.withoutGlow.rgba, p * 4)
                band += 1
            }
            if !reach[p] {
                farSum += luminance(glowing.rgba, p * 4)
                farCount += 1
            }
        }
        let gain: Double = band > 0 ? (withSum - withoutSum) / Double(band) : 0
        let far: Double = farCount > 0 ? farSum / Double(farCount) : 0
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(glowing.width) gain=\(String(format: "%.5f", gain)) "
              + "band=\(band) background=\(String(format: "%.5f", far)) far=\(farCount)")
        return (gain, band, far, farCount)
    }

    /// The flashes of one luminance series (research D8, as Prism Symphony's lit tests): swings of at least 0.1
    /// between local extremes, each direction change ending a swing; a swing counts when its darker end is below 0.8;
    /// two counted swings are one flash.
    static func flashCount(_ series: ArraySlice<Double>) -> Int {
        guard let first = series.first else { return 0 }
        var low: Double = first
        var high: Double = first
        var direction: Int = 0
        var start: Double = first
        var extreme: Double = first
        var counted: Int = 0
        for value in series.dropFirst() {
            if direction == 0 {
                low = min(low, value)
                high = max(high, value)
                if value - low >= flashSwing {
                    direction = 1
                    start = low
                    extreme = value
                } else if high - value >= flashSwing {
                    direction = -1
                    start = high
                    extreme = value
                }
                continue
            }
            let extends: Bool = direction > 0 ? value > extreme : value < extreme
            if extends {
                extreme = value
            } else if abs(extreme - value) >= flashSwing {
                if min(start, extreme) < flashDarker { counted += 1 }
                start = extreme
                extreme = value
                direction = -direction
            }
        }
        if direction != 0, min(start, extreme) < flashDarker { counted += 1 }
        return counted / 2
    }

    /// The most flashes of `series` in any window of `flashWindow` consecutive frames.
    static func worstWindow(_ series: [Double]) -> Int {
        guard series.count > flashWindow else { return flashCount(series[...]) }
        var worst: Int = 0
        for start in 0...(series.count - flashWindow) {
            worst = max(worst, flashCount(series[start..<(start + flashWindow)]))
        }
        return worst
    }

    /// Appends each `regionSize` × `regionSize` region's mean linear luminance of `image` to `series`.
    static func appendRegionMeans(_ image: StillImage, to series: inout [[Double]]) {
        let perSide: Int = image.width / regionSize
        for ry in 0..<perSide {
            for rx in 0..<perSide {
                var sum: Double = 0
                for y in (ry * regionSize)..<((ry + 1) * regionSize) {
                    for x in (rx * regionSize)..<((rx + 1) * regionSize) {
                        sum += luminance(image.rgba, (y * image.width + x) * 4)
                    }
                }
                series[ry * perSide + rx].append(sum / Double(regionSize * regionSize))
            }
        }
    }

    /// The parts of `snapshot` as the lit drawing draws them: the coloured copies of `ArchipelagoInterference`.
    static func colouredParts(_ snapshot: ArchipelagoSceneSnapshot,
                              level: HarmonicArchipelagoLevel) -> [ArchipelagoScenePart] {
        ArchipelagoInterference.colored(snapshot, level: level).parts
    }

    /// The keys of the parts of two part lists of one level whose meshes differ; nil if the part lists disagree.
    static func changedParts(_ before: [ArchipelagoScenePart],
                             _ after: [ArchipelagoScenePart]) -> [ArchipelagoPartKey]? {
        guard before.count == after.count else { return nil }
        var changed: [ArchipelagoPartKey] = []
        for i in 0..<before.count {
            let old: ArchipelagoScenePart = before[i]
            let new: ArchipelagoScenePart = after[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(ArchipelagoPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Checks the part builds of one change of `drawing` after the frame that applied it: exactly `changed` parts, or
    /// (when the superseded renderers pass the shared retire bound) those plus every part once; no program is
    /// recompiled unless the bound released everything. Returns whether the bound was reached.
    @discardableResult
    static func expectRebuilds(_ drawing: HarmonicArchipelagoLitDrawing, builds: Int, programs: Int, retired: Int,
                               changed: Int, parts: Int, classes: Int, label: String) -> Bool {
        let bounded: Bool = retired + changed > LitPartDrawing<ArchipelagoLitKey>.retiredLimit
        if bounded {
            #expect(drawing.partBuilds == builds + changed + parts,
                    "\(label): the \(changed) changed parts, then all \(parts) parts once after the bound")
            #expect(drawing.retiredCount == 0, "\(label): the bound released every retired renderer")
            #expect(drawing.programBuilds == programs + classes,
                    "\(label): the retire bound rebuilds each class's program once")
        } else {
            #expect(drawing.partBuilds == builds + changed, "\(label): only the \(changed) changed parts are rebuilt")
            #expect(drawing.programBuilds == programs, "\(label): no program is recompiled")
        }
        return bounded
    }

    /// The number of distinct part classes (programs) in `snapshot`.
    static func classCount(_ snapshot: ArchipelagoSceneSnapshot) -> Int {
        var classes: Set<Int> = []
        for part in snapshot.parts { classes.insert(ArchipelagoPartClass(kind: part.kind).rawValue) }
        return classes.count
    }

    /// A one-island step of a still level's target that changes some membrane's held state: the entry, the island
    /// and the new settings; nil when no still level has one.
    static func stateChangingStep(_ curriculum: ArchipelagoCurriculum) throws
        -> (entry: ArchipelagoCurriculumEntry, island: Int, settings: ArchipelagoSettings)? {
        let order: [String] = ["ha-041", "ha-021", "ha-061", "ha-001", "ha-081"]
        for id in order {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id, in: curriculum)
            let level: HarmonicArchipelagoLevel = entry.level
            let before: [Bool] = held(level, entry.target)
            for island in 0..<level.islands.count where level.islands[island].steps > 1 {
                let steps: Int = level.islands[island].steps
                for offset in 1..<steps {
                    var settings: ArchipelagoSettings = entry.target
                    settings.steps[island] = (settings.steps[island] + offset) % steps
                    if held(level, settings) != before { return (entry, island, settings) }
                }
            }
        }
        return nil
    }

    // MARK: - T-R03G0405-020 glow band and dark background (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        for id in Self.stillIDs {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id, in: curriculum)
            let phone: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(phone)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no background farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far background luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0405-020 flashes (SC-006, research D8, D9)

    @Test func beatDoesNotFlash() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let look: ArchipelagoLook = try Self.look(0)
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
            Self.appendRegionMeans(image, to: &series)
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        Self.finish(host, "flashes")

        var worst: Int = 0
        var worstRegion: Int = 0
        for (region, values) in series.enumerated() {
            #expect(values.count == Self.flashBeats, "region \(region): \(values.count) samples")
            let flashes: Int = Self.worstWindow(values)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flashes max=\(worst) region=\(worstRegion) regions=\(series.count) beats=\(Self.flashBeats) "
              + "window=\(Self.flashWindow)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times in one window")
    }

    // MARK: - T-R03G0405-020 Reduce Flashing (SC-006)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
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

    // MARK: - T-R03G0405-020 Reduce Motion holds the beat (SC-006, FR-005)

    @Test func reduceMotionHoldsTheBeat() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-041", in: curriculum)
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

    // MARK: - T-R03G0405-023 tiers (US5)

    @Test func tiersKeepTheClassOrder() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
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
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let level: HarmonicArchipelagoLevel = entry.level
        var snapshot: ArchipelagoSceneSnapshot = try Self.scene(entry, tier: 0)
        var coloured: [ArchipelagoScenePart] = Self.colouredParts(snapshot, level: level)
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == snapshot.parts.count, "every part is built once")
        var releases: Int = 0
        for tier in [2, 3, 0] {
            let next: ArchipelagoSceneSnapshot = try Self.scene(entry, tier: tier)
            let nextColoured: [ArchipelagoScenePart] = Self.colouredParts(next, level: level)
            guard let changed = Self.changedParts(coloured, nextColoured) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            let builds: Int = drawing.partBuilds
            let programs: Int = drawing.programBuilds
            let retired: Int = drawing.retiredCount
            let look: ArchipelagoLook = try Self.look(tier)
            drawing.setLook(look)
            let graph: EffectGraphDescription? = ArchipelagoLookTable.standard.glowGraph(tier: tier,
                                                                                         reduceFlashing: false)
            let wanted: EffectGraphDescription = graph ?? EffectGraphDescription.passThrough
            if scene.graph != wanted { scene.graph = wanted }
            scene.bypassEffects = graph == nil
            _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let bounded: Bool = Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired,
                                                    changed: changed.count, parts: next.parts.count,
                                                    classes: Self.classCount(next), label: "tier \(tier)")
            if bounded { releases += 1 }
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
            #expect(drawing.fallbackReason == nil, "tier \(tier): \(drawing.fallbackReason ?? "")")
            #expect(scene.bypassEffects == (tier == 3), "tier \(tier): the glow runs exactly when the tier has one")
            snapshot = next
            coloured = nextColoured
        }
        print("PROBE lit-tier-steps parts=\(snapshot.parts.count) builds=\(drawing.partBuilds) "
              + "programs=\(drawing.programBuilds) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0405-023 (SC-007; FR-004, FR-010, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-041", in: curriculum)
        let play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            play.level, settings: play.settings, tick: 0, tier: 0)
        let digestBefore: String = snapshot.digest
        let scene: EffectScene = try Self.effectScene(entry, settings: play.settings, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            Self.litDrawing(in: scene)?.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(Self.litDrawing(in: scene)?.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            play.level, settings: play.settings, tick: 0, tier: 0)
        print("PROBE lit-play \(entry.level.id) state=\(play.state.fingerprint == stateBefore) "
              + "level=\(play.level.fingerprint == levelBefore)")
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheUnlitScene() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-021", in: curriculum)
        let snapshot: ArchipelagoSceneSnapshot = try Self.scene(entry)
        let look: ArchipelagoLook = try Self.look(0)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        setupFailure.failSetupForTesting = true
        let buildFailure: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, HarmonicArchipelagoLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            let count: Int = Self.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) lit=\(count) reason=\(drawing.fallbackReason ?? "nil")")
            #expect(drawing.fallbackReason != nil, "\(name): a forced failure reports a reason")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(count > 0, "\(name): the unlit fallback draws the scene, not an empty frame")
            Self.finish(host, "fallback \(name)")
        }
    }

    /// Spec edge case (plan §Boundary APIs): a snapshot whose first membrane mesh is replaced by a mesh of another
    /// vertex count (the first island's) cannot be coloured; the drawing records `interferenceReason`, stays lit (no
    /// `fallbackReason`) and draws a non-empty frame.
    @Test func wrongMembraneMeshSetsTheInterferenceReason() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-021", in: curriculum)
        let base: ArchipelagoSceneSnapshot = try Self.scene(entry)
        var parts: [ArchipelagoScenePart] = base.parts
        var island: Mesh?
        for part in parts where part.kind == .island {
            island = part.mesh
            break
        }
        var replaced: Int?
        for i in 0..<parts.count where parts[i].kind == .membrane {
            replaced = i
            break
        }
        guard let wrong = island, let slot = replaced else {
            Issue.record("ha-021 needs an island and a membrane part")
            return
        }
        #expect(wrong.positions.count != parts[slot].mesh.positions.count, "the replacement has another vertex count")
        let membrane: ArchipelagoScenePart = parts[slot]
        parts[slot] = ArchipelagoScenePart(kind: .membrane, index: membrane.index, role: membrane.role, mesh: wrong)
        let doctored: ArchipelagoSceneSnapshot = ArchipelagoSceneSnapshot(
            levelFingerprint: base.levelFingerprint, settings: base.settings, tick: base.tick, tier: base.tier,
            detailTier: base.detailTier, parts: parts, vertexCount: base.vertexCount, drawCalls: base.drawCalls,
            boundsCentre: base.boundsCentre, boundsRadius: base.boundsRadius)

        let look: ArchipelagoLook = try Self.look(0)
        let drawing: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.useSnapshotForTesting(doctored)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = Self.litPixels(image)
        print("PROBE lit-interference \(entry.level.id) membrane=\(membrane.index) lit=\(count) "
              + "reason=\(drawing.interferenceReason ?? "nil")")
        #expect(drawing.interferenceReason != nil, "the refused membrane is recorded")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the scene is still drawn lit")
        Self.finish(host, "interference")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-001", in: curriculum)
        let scene: EffectScene = try Self.effectScene(entry, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the effect scene holds no lit drawing")
            return
        }
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: scene)
        let size: Int = Self.workSize
        let first: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(Self.litPixels(first) > 0, "the first frame shows the scene")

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

    /// FR-004: a membrane state is a uniform. A one-island step that flips some membrane's held state rebuilds exactly
    /// the parts whose coloured mesh changed (the island, the membranes whose geometry or interference values moved)
    /// and no part for the state flip itself; an equal setting rebuilds nothing.
    @Test func stateChangeRebuildsOnlyChangedMeshes() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        guard let step = try Self.stateChangingStep(curriculum) else {
            Issue.record("no one-island step of a still level changes a membrane's held state")
            return
        }
        let entry: ArchipelagoCurriculumEntry = step.entry
        let level: HarmonicArchipelagoLevel = entry.level
        let before: ArchipelagoSceneSnapshot = try Self.scene(entry)
        let after: ArchipelagoSceneSnapshot = try Self.scene(entry, settings: step.settings)
        guard let changed = Self.changedParts(Self.colouredParts(before, level: level),
                                              Self.colouredParts(after, level: level)) else {
            Issue.record("a step change changed the part list")
            return
        }
        let heldBefore: [Bool] = Self.held(level, entry.target)
        let heldAfter: [Bool] = Self.held(level, step.settings)
        var flipped: Int = 0
        var flippedWithoutMesh: Int = 0
        let changedKeys: Set<ArchipelagoPartKey> = Set(changed)
        for b in 0..<min(heldBefore.count, heldAfter.count) where heldBefore[b] != heldAfter[b] {
            flipped += 1
            if !changedKeys.contains(ArchipelagoPartKey(kind: .membrane, index: b)) { flippedWithoutMesh += 1 }
        }
        #expect(flipped > 0, "the step flips at least one held state")
        #expect(changedKeys.contains(ArchipelagoPartKey(kind: .island, index: step.island)), "the island changes")
        for key in changed {
            #expect(key.kind == .island || key.kind == .membrane, "\(key.kind.rawValue) \(key.index) changed")
        }

        let look: ArchipelagoLook = try Self.look(0)
        let drawing: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == before.parts.count, "every part is built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount

        drawing.update(settings: step.settings)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: after.parts.count, classes: Self.classCount(after), label: "state change")
        let afterUpdate: Int = drawing.partBuilds
        drawing.update(settings: step.settings)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "an equal setting rebuilds nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.interferenceReason == nil, "\(drawing.interferenceReason ?? "")")
        print("PROBE lit-state-rebuilds \(level.id) island=\(step.island) parts=\(before.parts.count) "
              + "changed=\(changed.count) flipped=\(flipped) flipped-without-mesh=\(flippedWithoutMesh)")
        Self.finish(host, "state-rebuilds")
    }

    /// FR-005, plan §Update: a tick step (beat 0 → 60, tick 0 → 1) rebuilds only membranes, exactly those whose
    /// coloured mesh changed with the tick; islands, stones and storm persist.
    @Test func tickStepRebuildsOnlyMembranes() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-081", in: curriculum)
        let level: HarmonicArchipelagoLevel = entry.level
        let look: ArchipelagoLook = try Self.look(0)
        let tick: Int = look.tick(beat: Self.tickBeat)
        #expect(look.tick(beat: 0) == 0 && tick == 1, "beat \(Self.tickBeat) is tick 1, beat 0 is tick 0")
        let before: ArchipelagoSceneSnapshot = try Self.scene(entry, tick: 0)
        let after: ArchipelagoSceneSnapshot = try Self.scene(entry, tick: tick)
        guard let changed = Self.changedParts(Self.colouredParts(before, level: level),
                                              Self.colouredParts(after, level: level)) else {
            Issue.record("a tick step changed the part list")
            return
        }
        var membranes: Int = 0
        for part in before.parts where part.kind == .membrane { membranes += 1 }
        for key in changed {
            #expect(key.kind == .membrane, "tick step: \(key.kind.rawValue) \(key.index) changed")
        }
        #expect(!changed.isEmpty && changed.count <= membranes, "tick step: \(changed.count) of \(membranes)")

        let drawing: HarmonicArchipelagoLitDrawing = try HarmonicArchipelagoLitDrawing(
            level: level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == before.parts.count, "every part is built once")
        let builds: Int = drawing.partBuilds
        let programs: Int = drawing.programBuilds
        let retired: Int = drawing.retiredCount
        drawing.setBeat(Self.tickBeat)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: Double(Self.tickBeat) / 60)
        Self.expectRebuilds(drawing, builds: builds, programs: programs, retired: retired, changed: changed.count,
                            parts: after.parts.count, classes: Self.classCount(after), label: "tick step")
        let afterStep: Int = drawing.partBuilds
        drawing.setBeat(Self.tickBeat + 1)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterStep, "a beat within the same tick rebuilds nothing")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.interferenceReason == nil, "\(drawing.interferenceReason ?? "")")
        print("PROBE lit-tick-rebuilds \(level.id) parts=\(before.parts.count) membranes=\(membranes) "
              + "changed=\(changed.count) total=\(drawing.partBuilds)")
        Self.finish(host, "tick-rebuilds")
    }

    // MARK: - T-R03G0405-024 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        for id in Self.stillIDs {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkThirds(m)

            let png: Data = try StillImageEncoder.pngData(m.withGlow)
            print("PROBE lit-still \(id) sha256=\(StableHash.sha256Hex([UInt8](png)))")
            if let folder, !folder.isEmpty {
                let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try png.write(to: directory.appendingPathComponent("\(id).png"))
            }
        }
    }
}
#endif
