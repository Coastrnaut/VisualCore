// PrismSymphonyLitStillTests — feature R03-G03-05 T-R03G0305-022, T-R03G0305-025, T-R03G0305-026 (agent G)
// (FR-R03G0305-002, 004, 005, 007, 008, 010, 011, 012; SC-R03G0305-002, 004, 005, 006, 007, 008; US1 AC1, US2 AC3,
// US3 AC3, US4, US5; research D5, D8, D9; contracts/look.md). Real GL frames of the lit, glowing prisms and voices.
//
// Per research D9 a level is measured with two draws on one host at one size: (1) `PrismSymphonyLitDrawing` alone (no
// glow) and (2) `PrismSymphonyPresentation.scene` with the tier's glow. The part masks are the shared
// `ProjectedCoverage` of each part class's meshes under `projection(aspect: 1) · view()` of
// `PrismSymphonySceneCompiler.camera` (rows top down, like `StillImage`). A class's measured pixels are the pixels
// covered by that class only (no other voice or class projects there, so depth order cannot mislabel them), eroded
// by 1 px (edge rasterisation). A voice section's pixels (SC-002) are the exclusive pixels of its voice that the
// triangles of the voice mesh lying wholly inside [x0 + c, x1 − c] cover, (x0, x1) = `PrismSceneLayout.segment` and
// c the look's cross-over length; sections with fewer than 20 such pixels are skipped and counted.
//   - glowBandAndDarkBackground (T-022; SC-005; US4 AC1): ps-001, ps-021, ps-041, ps-061 and ps-081 at their target,
//     tier 0, 1,290 × 1,290 px (the phone width): the 4-px band outside the voice silhouettes (dilation minus every
//     part) gains ≥ 0.02 mean linear luminance from (1) to (2); background farther than 16 px from every part stays
//     below 0.05 in (2). Prints `PROBE glow-band`.
//   - beatDoesNotFlash (T-022; SC-006; research D8): 120 consecutive beats (one period) of ps-081 at tier 0,
//     128 × 128 px; every 8 × 8 region's mean linear luminance shows at most 3 flashes. Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-022; US4 AC3): ps-081 through the presentation with Reduce Flashing has
//     no `lastError`, runs the glow graph's flash limiter (once) and keeps 0.3 … 0.7 of the normal band gain. Prints
//     `PROBE reduce-flashing`.
//   - heldBeatFramesAreByteEqual (T-022; SC-006; FR-005): with the beat held at 0 (Reduce Motion is the caller's beat
//     0) the frames at frame indices 0 and 37 are byte-equal; beat 37 itself changes the frame. Prints
//     `PROBE held-beat`.
//   - tiersKeepTheSectionHues (T-025; US5 AC1): ps-081 at tiers 0 … 3 keeps every measured section hue within 15°;
//     tier 3's band changes by < 0.005 (no glow).
//   - tierStepsRebuildOnlyChangedDetail (T-025): presentation tier steps 0 → 2 → 3 → 0 rebuild exactly the parts
//     whose mesh the detail tier changed, recompile no program and keep `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched, fallbackDrawsTheUnlitScene, lifecycleRedrawsTheFirstFrame,
//     settingUpdateRebuildsOnlyThePrismAndItsVoices (T-025; SC-007; FR-004, FR-010, FR-011): the last one turns one
//     prism so that a ring's sounded state changes; only that prism and the voices whose hues changed are rebuilt
//     (the ring change is uniforms only, US3 AC3); colouringRefusalDrawsConstantSourceHues (T-033) forces the
//     colouring to refuse and checks the constant source hue h(v, 0) with a lit frame.
//   - litStillsShowTheLook (T-026; SC-002, SC-008): the five levels at tier 0, target setting, beat 0, 512 × 512 px;
//     mean luminance voice > sounded ring > prism > link > background (absent classes skipped) and every measured
//     section hue within 15° of its hue-wheel colour's hue; each still prints `PROBE lit-still <id> sha256=<hex>` of
//     its PNG bytes and, when `VC_WRITE_STILLS` names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is
//     written there as <id>.png.
// Every host is destroyed with no leaked GPU object. No wall-clock asserts. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
@testable import PrismSymphonyExperience

@Suite(.serialized) @MainActor struct PrismSymphonyLitStillTests {
    /// The still edge in pixels (research D9).
    static let size: Int = 512
    /// The edge of the tier, lifecycle and rebuild frames in pixels (short runs; nothing there is evidence imagery).
    static let workSize: Int = 256
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The beats of the flash test: one full beat period (120 frames, 2 s at 60 frames per second).
    static let flashBeats: Int = 120
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["ps-001", "ps-021", "ps-041", "ps-061", "ps-081"]
    /// The level drawn at every tier and animated for the flash count.
    static let largestID: String = "ps-081"
    /// The second frame index of the held-beat test.
    static let heldFrame: Int = 37
    /// A channel above this value is not black.
    static let blackThreshold: UInt8 = 8
    /// The largest allowed difference between a section's mean hue and its hue-wheel hue, degrees.
    static let hueTolerance: Double = 15
    /// Sections with fewer measured pixels are skipped and counted (SC-002).
    static let leastSectionPixels: Int = 20
    /// The view edge of the band measurement: the phone width (1,290 px), so tubes and the glow radius keep their
    /// phone proportions.
    static let bandSize: Int = 1290
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the voice silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far background, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far background.
    static let farLimit: Double = 0.05
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region over the 120 beats.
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

    /// The projected coverage of one scene at one size: per voice, per class and of every part, with the measured
    /// (exclusive, 1-px eroded) pixels of each.
    struct SceneMasks {
        /// Voice v's full coverage, by voice index.
        let voices: [ProjectedCoverage]
        /// Every voice's full coverage.
        let allVoices: ProjectedCoverage
        /// Every part's coverage.
        let parts: ProjectedCoverage
        /// Measured pixels of voice v (only voice v projects there), eroded by 1 px.
        let voiceOnly: [ProjectedCoverage]
        /// Measured pixels of the prisms, rings and link part.
        let prismOnly: ProjectedCoverage
        let ringOnly: ProjectedCoverage
        let linkOnly: ProjectedCoverage
        /// Pixels farther than 1 px from every part.
        let background: ProjectedCoverage
    }

    /// The two draws of one level and tier, with its masks.
    struct LitMeasure {
        let id: String
        let tier: Int
        let entry: PrismCurriculumEntry
        let look: PrismLook
        let snapshot: PrismSceneSnapshot
        let masks: SceneMasks
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: PrismCurriculum) throws -> PrismCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw PrismSymphonySceneError.settings("missing level \(id)")
    }

    /// The scene of `entry` at `settings` (its target when nil) and `tier`.
    static func scene(_ entry: PrismCurriculumEntry, settings: PrismSettings? = nil,
                      tier: Int = 0) throws -> PrismSceneSnapshot {
        try PrismSymphonySceneCompiler.compile(entry.level, settings: settings ?? entry.target, tier: tier)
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

    /// The exact piecewise sRGB encoding of a linear value clamped to 0 … 1.
    static func encode(_ linear: Double) -> Double {
        let x: Double = min(max(linear, 0), 1)
        return x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
    }

    /// The HSV hue in degrees of `c`, or nil for a grey.
    static func hue(_ c: SIMD3<Double>) -> Double? {
        let high: Double = max(c.x, max(c.y, c.z))
        let low: Double = min(c.x, min(c.y, c.z))
        let d: Double = high - low
        guard d > 1e-9 else { return nil }
        var h: Double
        if high == c.x {
            h = (c.y - c.z) / d
        } else if high == c.y {
            h = 2 + (c.z - c.x) / d
        } else {
            h = 4 + (c.x - c.y) / d
        }
        h *= 60
        if h < 0 { h += 360 }
        return h
    }

    /// The circular distance of two hues, degrees.
    static func hueDistance(_ a: Double, _ b: Double) -> Double {
        let d: Double = abs(a - b).truncatingRemainder(dividingBy: 360)
        return min(d, 360 - d)
    }

    /// The HSV hue of the sRGB-encoded hue-wheel colour of step `step`.
    static func wheelHue(_ step: Int) -> Double? {
        let l: SIMD3<Double> = HueWheel.z12.linear(step: Double(step))
        return hue(SIMD3<Double>(encode(l.x), encode(l.y), encode(l.z)))
    }

    /// The framing camera's view-projection at aspect 1.
    static func viewProjection(_ snapshot: PrismSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = PrismSymphonySceneCompiler.camera(snapshot)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The masks of `snapshot` at `size` × `size` (see the file header).
    static func masks(_ snapshot: PrismSceneSnapshot, size: Int) -> SceneMasks {
        let matrix: Mat4 = viewProjection(snapshot)
        var voiceMeshes: [[Mesh]] = [[], [], []]
        var prismMeshes: [Mesh] = []
        var ringMeshes: [Mesh] = []
        var linkMeshes: [Mesh] = []
        var allMeshes: [Mesh] = []
        for part in snapshot.parts {
            allMeshes.append(part.mesh)
            switch part.kind {
            case .voice:
                if part.index >= 0 && part.index < voiceMeshes.count { voiceMeshes[part.index].append(part.mesh) }
            case .prism:
                prismMeshes.append(part.mesh)
            case .ring:
                ringMeshes.append(part.mesh)
            case .links:
                linkMeshes.append(part.mesh)
            }
        }
        var layers: [ProjectedCoverage] = []
        for meshes in voiceMeshes {
            layers.append(ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size))
        }
        let prism: ProjectedCoverage = ProjectedCoverage.mask(prismMeshes, viewProjection: matrix, size: size)
        let ring: ProjectedCoverage = ProjectedCoverage.mask(ringMeshes, viewProjection: matrix, size: size)
        let link: ProjectedCoverage = ProjectedCoverage.mask(linkMeshes, viewProjection: matrix, size: size)
        let voices: [ProjectedCoverage] = layers
        layers.append(prism)
        layers.append(ring)
        layers.append(link)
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
        var voiceOnly: [ProjectedCoverage] = []
        var voiceUnion: [Bool] = [Bool](repeating: false, count: count)
        for voice in voices {
            voiceOnly.append(only(voice))
            for p in 0..<count where voice.cells[p] { voiceUnion[p] = true }
        }
        let parts: ProjectedCoverage = ProjectedCoverage.mask(allMeshes, viewProjection: matrix, size: size)
        let near: ProjectedCoverage = parts.dilated(radius: 1)
        var background: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count { background[p] = !near.cells[p] }
        return SceneMasks(voices: voices, allVoices: ProjectedCoverage(size: size, cells: voiceUnion), parts: parts,
                          voiceOnly: voiceOnly, prismOnly: only(prism), ringOnly: only(ring), linkOnly: only(link),
                          background: ProjectedCoverage(size: size, cells: background))
    }

    /// The triangles of `mesh` whose three vertices lie at world x in `low` … `high` (a voice section's interior).
    static func section(_ mesh: Mesh, low: Double, high: Double) -> Mesh {
        var out: Mesh = mesh
        var kept: [UInt32] = []
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            var inside: Bool = true
            for corner in 0..<3 {
                let x: Double = mesh.positions[Int(mesh.indices[t + corner])].x
                if x < low || x > high { inside = false }
            }
            if inside {
                kept.append(mesh.indices[t])
                kept.append(mesh.indices[t + 1])
                kept.append(mesh.indices[t + 2])
            }
            t += 3
        }
        out.indices = kept
        return out
    }

    /// The lit drawing inside a presentation scene, or the scene itself.
    static func litDrawing(in scene: RenderScene) -> PrismSymphonyLitDrawing? {
        if let drawing = scene as? PrismSymphonyLitDrawing { return drawing }
        guard let effect = scene as? EffectScene else { return nil }
        return PrismSymphonyPresentation.litDrawing(of: effect)
    }

    /// The presentation scene of `entry` at `snapshot`'s setting and `tier`.
    static func presentation(_ entry: PrismCurriculumEntry, _ snapshot: PrismSceneSnapshot, settings: PrismSettings,
                             tier: Int, reduceFlashing: Bool = false) throws -> EffectScene {
        try PrismSymphonyPresentation.scene(snapshot: snapshot, level: entry.level, settings: settings, tier: tier,
                                            reduceFlashing: reduceFlashing)
    }

    /// Draws `entry` at its target setting, beat 0 and `tier`: the lit drawing without glow and the presentation
    /// scene with glow, both on one host at `size` × `size`, then the masks.
    static func measure(_ entry: PrismCurriculumEntry, tier: Int,
                        size: Int = PrismSymphonyLitStillTests.size) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let snapshot: PrismSceneSnapshot = try scene(entry, tier: tier)
        let look: PrismLook = try PrismLookTable.standard.tier(tier)

        let litDrawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                          settings: entry.target, look: look,
                                                                          reduceFlashing: false)
        litDrawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: litDrawing)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(litDrawing.fallbackReason == nil, "\(label): \(litDrawing.fallbackReason ?? "")")
        #expect(litDrawing.coloringReason == nil, "\(label): \(litDrawing.coloringReason ?? "")")

        let glowing: EffectScene = try presentation(entry, snapshot, settings: entry.target, tier: tier)
        Self.litDrawing(in: glowing)?.setBeat(0)
        host.replaceScene(glowing)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(glowing.lastError == nil, "\(label): \(String(describing: glowing.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        #expect(Self.litDrawing(in: glowing)?.fallbackReason == nil, "\(label): the presentation draws lit")
        finish(host, label)

        return LitMeasure(id: id, tier: tier, entry: entry, look: look, snapshot: snapshot,
                          masks: masks(snapshot, size: size), withoutGlow: withoutGlow, withGlow: withGlow)
    }

    /// SC-002 luminance order on the glowing still: voice > sounded ring > prism > link > background, absent classes
    /// skipped (every ring is sounded at the target setting, SC-004).
    static func checkOrder(_ m: LitMeasure) {
        let judgement: PrismJudgement = PrismSymphonyField.judge(m.entry.level, m.entry.target)
        for (j, roots) in judgement.junctionRoots.enumerated() {
            #expect(!roots.isEmpty, "\(m.id): junction \(j) is not sounded at the target")
        }
        var voiceCells: [Bool] = [Bool](repeating: false, count: m.masks.parts.cells.count)
        for voice in m.masks.voiceOnly {
            for p in 0..<voiceCells.count where voice.cells[p] { voiceCells[p] = true }
        }
        let names: [String] = ["voice", "ring", "prism", "link", "background"]
        let layers: [[Bool]] = [voiceCells, m.masks.ringOnly.cells, m.masks.prismOnly.cells, m.masks.linkOnly.cells,
                                m.masks.background.cells]
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        var counts: [Int] = []
        for slot in 0..<layers.count {
            var sum: Double = 0
            var count: Int = 0
            for p in 0..<layers[slot].count where layers[slot][p] {
                sum += luminance(m.withGlow.rgba, p * 4)
                count += 1
            }
            counts.append(count)
            guard count > 0 else { continue }
            let mean: Double = sum / Double(count)
            present.append((names[slot], mean))
            line += " \(names[slot])=\(String(format: "%.4f", mean))/\(count)"
        }
        print(line)
        #expect(counts[0] > 0, "\(m.id): no voice pixel")
        #expect(counts[1] > 0, "\(m.id): no ring pixel")
        #expect(counts[2] > 0, "\(m.id): no prism pixel")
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

    /// SC-002 section hues: every voice section's mean sRGB-encoded colour on the glowing frame within 15° of its
    /// hue-wheel colour's hue; returns the measured and the skipped section counts.
    @discardableResult
    static func checkSectionHues(_ m: LitMeasure) -> (checked: Int, skipped: Int) {
        let level: PrismSymphonyLevel = m.entry.level
        let hues: [[HueStep]] = PrismSymphonyField.hues(level, m.entry.target)
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        let matrix: Mat4 = viewProjection(m.snapshot)
        let size: Int = m.withGlow.width
        let margin: Double = m.look.crossOver
        var checked: Int = 0
        var skipped: Int = 0
        var worst: Double = 0
        for part in m.snapshot.parts where part.kind == .voice {
            let v: Int = part.index
            guard v >= 0 && v < hues.count && v < m.masks.voiceOnly.count else {
                Issue.record("\(m.id): voice part \(v) outside the level's voices")
                continue
            }
            for k in 0..<hues[v].count {
                let span: (x0: Double, x1: Double) = layout.segment(VoicePosition(voice: v, k: k))
                let low: Double = span.x0 + margin
                let high: Double = span.x1 - margin
                guard high > low else {
                    skipped += 1
                    continue
                }
                let piece: Mesh = section(part.mesh, low: low, high: high)
                let cover: ProjectedCoverage = ProjectedCoverage.mask([piece], viewProjection: matrix, size: size)
                let exclusive: [Bool] = m.masks.voiceOnly[v].cells
                var sum: SIMD3<Double> = .zero
                var count: Int = 0
                for p in 0..<cover.cells.count where cover.cells[p] && exclusive[p] {
                    let o: Int = p * 4
                    sum += SIMD3<Double>(Double(m.withGlow.rgba[o]), Double(m.withGlow.rgba[o + 1]),
                                         Double(m.withGlow.rgba[o + 2])) / 255
                    count += 1
                }
                guard count >= leastSectionPixels else {
                    skipped += 1
                    continue
                }
                let mean: SIMD3<Double> = sum / Double(count)
                guard let measured = hue(mean), let wanted = wheelHue(hues[v][k].rawValue) else {
                    Issue.record("\(m.id) tier \(m.tier): voice \(v) section \(k) mean \(mean) has no hue")
                    continue
                }
                let distance: Double = hueDistance(measured, wanted)
                worst = max(worst, distance)
                checked += 1
                #expect(distance <= hueTolerance,
                        "\(m.id) tier \(m.tier): voice \(v) section \(k) hue \(measured) vs \(wanted) (\(count) px)")
            }
        }
        print("PROBE lit-hue \(m.id) tier=\(m.tier) sections=\(checked) skipped=\(skipped) "
              + "worst=\(String(format: "%.2f", worst))")
        #expect(checked > 0, "\(m.id) tier \(m.tier): no section has \(leastSectionPixels) measured pixels")
        return (checked, skipped)
    }

    /// SC-005: the band gain of `withGlow` (the measure's glowing frame when nil) over the frame without glow (mean
    /// linear luminance of the 4-px band outside the voice silhouettes that is no part), and the far background's
    /// mean luminance (farther than 16 px from every part), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowing: StillImage = withGlow ?? m.withGlow
        let count: Int = glowing.width * glowing.height
        let near: [Bool] = m.masks.allVoices.dilated(radius: bandRadius).cells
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

    /// The flashes of one luminance series (research D8): swings of at least 0.1 between local extremes, each
    /// direction change ending a swing; a swing counts when its darker end is below 0.8; two counted swings are one
    /// flash.
    static func flashCount(_ series: [Double]) -> Int {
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

    /// The count of pixels of `image` with a channel above the black threshold.
    static func litPixels(_ image: StillImage) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where lit(image.rgba, p * 4) {
            count += 1
        }
        return count
    }

    /// The parts of two snapshots of one level whose meshes differ; nil if the part lists disagree.
    static func changedParts(_ before: PrismSceneSnapshot, _ after: PrismSceneSnapshot) -> [PrismPartKey]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [PrismPartKey] = []
        for i in 0..<before.parts.count {
            let old: PrismScenePart = before.parts[i]
            let new: PrismScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(PrismPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// The sounded flag of every junction at `settings` (the judgement only).
    static func sounded(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [Bool] {
        let judgement: PrismJudgement = PrismSymphonyField.judge(level, settings)
        var out: [Bool] = []
        for roots in judgement.junctionRoots { out.append(!roots.isEmpty) }
        return out
    }

    /// A one-prism turn of a still level's target that changes the prism's transfer and some ring's sounded state:
    /// the entry, the turned prism, the new settings; nil when no still level has one.
    static func ringChangingTurn(_ curriculum: PrismCurriculum) throws
        -> (entry: PrismCurriculumEntry, prism: Int, settings: PrismSettings)? {
        for id in stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let level: PrismSymphonyLevel = entry.level
            let before: [Bool] = sounded(level, entry.target)
            let transfers: [Int] = PrismSymphonyField.transfers(level, entry.target)
            for prism in level.adjustablePrisms {
                let allowed: Int = level.prisms[prism].allowed.count
                for offset in 1..<allowed {
                    var indices: [Int] = entry.target.indices
                    indices[prism] = (indices[prism] + offset) % allowed
                    let settings: PrismSettings = PrismSettings(indices: indices)
                    guard PrismSymphonyField.transfers(level, settings)[prism] != transfers[prism] else { continue }
                    if sounded(level, settings) != before { return (entry, prism, settings) }
                }
            }
        }
        return nil
    }

    // MARK: - T-R03G0305-022 glow band and dark background (SC-005)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let phone: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(phone)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no background farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far background luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0305-022 flashes (SC-006, research D8)

    @Test func beatDoesNotFlash() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        let scene: EffectScene = try Self.presentation(entry, snapshot, settings: entry.target, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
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
            let flashes: Int = Self.flashCount(values)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flashes max=\(worst) region=\(worstRegion) regions=\(series.count) beats=\(Self.flashBeats)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times")
    }

    // MARK: - T-R03G0305-022 Reduce Flashing (US4 AC3)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let reduced: EffectScene = try Self.presentation(entry, full.snapshot, settings: entry.target, tier: 0,
                                                         reduceFlashing: true)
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

    // MARK: - T-R03G0305-022 held beat (SC-006, FR-005)

    @Test func heldBeatFramesAreByteEqual() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-041", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        let scene: EffectScene = try Self.presentation(entry, snapshot, settings: entry.target, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        drawing.setBeat(0)
        let first: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        drawing.setBeat(0)
        let held: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                        time: Double(Self.heldFrame) / 60)
        drawing.setBeat(Self.heldFrame)
        let moving: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                          time: Double(Self.heldFrame) / 60)
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "held-beat")
        print("PROBE held-beat equal=\(first == held) animated=\(first != moving) frame=\(Self.heldFrame)")
        #expect(first == held, "frames 0 and \(Self.heldFrame) with the beat held at 0 are byte-equal")
        #expect(first != moving, "beat \(Self.heldFrame) changes the frame (the wave and rhythm are live)")
    }

    // MARK: - T-R03G0305-025 tiers (US5 AC1)

    @Test func tiersKeepTheSectionHues() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier, size: Self.workSize)
            Self.checkSectionHues(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    /// The number of distinct part classes (programs) in `snapshot`.
    static func classCount(_ snapshot: PrismSceneSnapshot) -> Int {
        var classes: Set<Int> = []
        for part in snapshot.parts { classes.insert(PrismPartClass(kind: part.kind).rawValue) }
        return classes.count
    }

    @Test func tierStepsRebuildOnlyChangedDetail() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        var snapshot: PrismSceneSnapshot = try Self.scene(entry, tier: 0)
        let scene: EffectScene = try Self.presentation(entry, snapshot, settings: entry.target, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        var programs: Int = drawing.programBuilds
        var builds: Int = drawing.partBuilds
        var releases: Int = 0
        #expect(builds == snapshot.parts.count, "every part is built once")
        for tier in [2, 3, 0] {
            let next: PrismSceneSnapshot = try Self.scene(entry, tier: tier)
            guard let changed = Self.changedParts(snapshot, next) else {
                Issue.record("tier \(tier): the part list changed")
                break
            }
            try PrismSymphonyPresentation.apply(tier: tier, reduceFlashing: false, to: scene)
            drawing.update(snapshot: next, level: entry.level, settings: entry.target)
            // More than `LitPartDrawing.retiredLimit` superseded renderers release everything at the next sync (the
            // shared memory bound; the draw syncs once more in the same frame), which then rebuilds every part and
            // every class's program once, by design.
            let retiring: Int = drawing.retiredCount + changed.count
            let bounded: Bool = retiring > LitPartDrawing<PrismPartKey>.retiredLimit
            _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
            if bounded {
                releases += 1
                #expect(drawing.partBuilds == builds + changed.count + next.parts.count,
                        "tier \(tier): the \(changed.count) changed parts, then all parts once after the bound")
                #expect(drawing.retiredCount == 0, "tier \(tier): the bound released every retired renderer")
                #expect(drawing.programBuilds == programs + Self.classCount(next),
                        "tier \(tier): the retire bound rebuilds each class's program once")
            } else {
                #expect(drawing.partBuilds == builds + changed.count,
                        "tier \(tier): only the \(changed.count) parts whose detail changed are rebuilt")
                #expect(drawing.programBuilds == programs, "tier \(tier): no program is recompiled")
            }
            programs = drawing.programBuilds
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
            #expect(drawing.fallbackReason == nil, "tier \(tier): \(drawing.fallbackReason ?? "")")
            #expect(scene.bypassEffects == (tier == 3), "tier \(tier): the glow runs exactly when the tier has one")
            builds = drawing.partBuilds
            snapshot = next
        }
        print("PROBE lit-tier-steps parts=\(snapshot.parts.count) builds=\(drawing.partBuilds) "
              + "programs=\(drawing.programBuilds) bounded-releases=\(releases)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0305-025 (SC-007; FR-004, FR-010, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-041", in: curriculum)
        let play: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(play.level,
                                                                                 settings: play.state.settings,
                                                                                 tier: 0)
        let digestBefore: String = snapshot.digest
        let scene: EffectScene = try Self.presentation(entry, snapshot, settings: play.state.settings, tier: 0)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            Self.litDrawing(in: scene)?.setBeat(frame)
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(Self.litDrawing(in: scene)?.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(play.level,
                                                                              settings: play.state.settings,
                                                                              tier: 0)
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheUnlitScene() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-021", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                            settings: entry.target, look: look,
                                                                            reduceFlashing: false)
        setupFailure.failSetupForTesting = true
        let buildFailure: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                            settings: entry.target, look: look,
                                                                            reduceFlashing: false)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PrismSymphonyLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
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

    /// T-R03G0305-033 (spec Edge Cases, T-021): a snapshot of another setting makes `PrismHueColoring.voices` refuse;
    /// the drawing stays lit (no `fallbackReason`), records `coloringReason` and draws every voice at its constant
    /// source hue h(v, 0) (uv.x = h(v, 0) ÷ 12 on every vertex).
    @Test func colouringRefusalDrawsConstantSourceHues() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-021", in: curriculum)
        let other: PrismSnapshotPair = try Self.mismatchedSnapshot(entry)
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: other.snapshot, level: entry.level,
                                                                       settings: other.settings, look: look,
                                                                       reduceFlashing: false)
        let hues: [[HueStep]] = PrismSymphonyField.hues(entry.level, other.settings)
        var voices: Int = 0
        for part in other.snapshot.parts where part.kind == .voice {
            voices += 1
            guard let mesh = drawing.voiceMeshes[part.index] else {
                Issue.record("voice \(part.index) has no drawn mesh")
                continue
            }
            let expected: Double = Double(hues[part.index][0].rawValue) / Double(HueStep.count)
            var worst: Double = 0
            for uv in mesh.uvs { worst = max(worst, abs(uv.x - expected)) }
            #expect(worst <= 1e-12, "voice \(part.index): uv.x off h(v, 0) ÷ 12 by \(worst)")
            #expect(mesh.positions == part.mesh.positions, "voice \(part.index): positions unchanged")
        }
        #expect(voices > 0, "the snapshot holds voice parts")
        #expect(drawing.coloringReason != nil, "the refusal is recorded")
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let count: Int = Self.litPixels(image)
        print("PROBE lit-coloring \(entry.level.id) voices=\(voices) lit=\(count) "
              + "reason=\(drawing.coloringReason ?? "nil")")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(count > 0, "the voices are still drawn lit")
        Self.finish(host, "coloring")
    }

    /// A snapshot compiled at the level's start setting with the target setting as the drawing's setting (so the
    /// colouring refuses it as a snapshot of another setting); falls back to swapping them if start equals target.
    static func mismatchedSnapshot(_ entry: PrismCurriculumEntry) throws -> PrismSnapshotPair {
        let start: PrismSettings = entry.level.startSettings
        #expect(start != entry.target, "\(entry.level.id): start and target differ")
        let snapshot: PrismSceneSnapshot = try Self.scene(entry, settings: start)
        return PrismSnapshotPair(snapshot: snapshot, settings: entry.target)
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-001", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        let scene: EffectScene = try Self.presentation(entry, snapshot, settings: entry.target, tier: 0)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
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

    @Test func settingUpdateRebuildsOnlyThePrismAndItsVoices() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        guard let turn = try Self.ringChangingTurn(curriculum) else {
            Issue.record("no one-prism turn of a still level changes a ring's sounded state")
            return
        }
        let entry: PrismCurriculumEntry = turn.entry
        let level: PrismSymphonyLevel = entry.level
        let look: PrismLook = try PrismLookTable.standard.tier(0)
        let before: PrismSceneSnapshot = try Self.scene(entry)
        let after: PrismSceneSnapshot = try Self.scene(entry, settings: turn.settings)
        guard let changed = Self.changedParts(before, after) else {
            Issue.record("a setting change changed the part list")
            return
        }
        #expect(changed == [PrismPartKey(kind: .prism, index: turn.prism)], "only prism \(turn.prism) changes shape")
        let colouredBefore: [Int: Mesh] = try PrismHueColoring.voices(level: level, settings: entry.target,
                                                                      snapshot: before, crossOver: look.crossOver)
        let colouredAfter: [Int: Mesh] = try PrismHueColoring.voices(level: level, settings: turn.settings,
                                                                     snapshot: after, crossOver: look.crossOver)
        var recoloured: [Int] = []
        for voice in 0..<level.voices.count where colouredBefore[voice] != colouredAfter[voice] {
            recoloured.append(voice)
        }
        var crossing: [Int] = []
        for voice in 0..<level.voices.count where level.voices[voice].path.contains(turn.prism) {
            crossing.append(voice)
        }
        #expect(recoloured == crossing, "exactly the voices through prism \(turn.prism) change hue")
        #expect(!recoloured.isEmpty, "the turned prism recolours at least one voice")

        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: before, level: level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        let programs: Int = drawing.programBuilds
        let first: Int = drawing.partBuilds
        #expect(first == before.parts.count, "every part is built once")

        drawing.update(snapshot: after, level: level, settings: turn.settings)
        let updated: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == first + 1 + recoloured.count,
                "only the prism and the \(recoloured.count) recoloured voices are rebuilt; no ring mesh")
        #expect(drawing.programBuilds == programs, "an update recompiles no program")
        let afterUpdate: Int = drawing.partBuilds
        drawing.update(snapshot: after, level: level, settings: turn.settings)
        _ = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(drawing.partBuilds == afterUpdate, "an equal snapshot and setting rebuild nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.workSize, height: Self.workSize, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(drawing.coloringReason == nil, "\(drawing.coloringReason ?? "")")
        print("PROBE lit-rebuilds \(level.id) prism=\(turn.prism) parts=\(before.parts.count) "
              + "voices=\(recoloured.count) total=\(drawing.partBuilds)")
        Self.finish(host, "rebuilds")
    }

    // MARK: - T-R03G0305-026 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkSectionHues(m)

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
/// A snapshot and the (different) setting a test hands the drawing with it.
struct PrismSnapshotPair {
    /// The compiled snapshot.
    let snapshot: PrismSceneSnapshot
    /// The setting handed to the drawing.
    let settings: PrismSettings
}
#endif
