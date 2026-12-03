// HarmonicHelixLitStillTests — feature R03-G01-05 T-R03G0105-010, T-R03G0105-013, T-R03G0105-016, T-R03G0105-017
// (agent D) (FR-R03G0105-005, 006, 009, 010, 011, 012; SC-R03G0105-002, 003, 004, 007, 008; US1 AC1, US2 AC1–AC2,
// US3 AC1, US4 AC2, US5; research D6, D7, D8; contracts/look.md). Real GL stills of the lit, glowing scene:
//   - litStillsShowTheLook (T-010, T-017; SC-002, SC-003): hh-001, hh-021, hh-041, hh-061 and hh-081 at their
//     witness setting, tick 0, tier 0, 256 × 256 px. Per research D7 each level is drawn three times on one host:
//     (1) the unlit `HarmonicHelixGeometryDrawing` gives a class per pixel by the nearest role chromaticity (black is
//     background; a second unlit draw with the markers recoloured as volumes separates markers from rings),
//     (2) the lit drawing alone (no glow), (3) `HarmonicHelixPresentation.scene` with the tier's glow. On pass 3:
//     mean decoded luminance spiral > ring > volume > background (absent classes skipped; markers are left out of
//     the order), and each spiral's mean hue (HSV hue of the mean sRGB-encoded colour of its pixels) within 15° of
//     its role's encoded hue. Glow band, measured on the same three passes at 1,290 × 1,290 px (the phone width):
//     the 4-px band outside the spirals (square dilation minus every part) gains ≥ 0.02 mean linear luminance from
//     pass 2 to pass 3; background farther than 16 px from every part stays
//     below 0.05 in pass 3. Each still prints `PROBE lit-still <id> sha256=<hex>` of its PNG bytes and, when
//     `VC_WRITE_STILLS` names a folder, is written there as <id>.png.
//   - tiersKeepTheRoleHue (T-013; US3 AC1): hh-081 at tiers 0 … 3 keeps every spiral's hue within 15°; at tier 3
//     the band changes by < 0.005 (no glow).
//   - spinDoesNotFlash (T-010; SC-004; research D8): 60 consecutive spin ticks of hh-081 at tier 0, 128 × 128 px;
//     every 8 × 8 region's mean linear luminance shows at most 3 flashes (pairs of opposing swings ≥ 0.1 whose
//     darker state is below 0.8). Prints `PROBE flashes max=<n>`.
//   - drawingLeavesThePlayUntouched, fallbackDrawsTheUnlitScene, releaseRebuildsTheSamePixels (T-016; SC-007).
//   - reduceFlashingHalvesTheGlowAndLimits (T-024), presentationSurvivesContextLossResizeAndMemoryWarning (T-025),
//     updateAndTierStepsRebuildOnlyWhatChanged (T-026): convergence round 1.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

@Suite(.serialized) @MainActor struct HarmonicHelixLitStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The flash-test view edge in pixels.
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The spin ticks of the flash test (one second at 60 frames per second).
    static let flashTicks: Int = 60
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["hh-001", "hh-021", "hh-041", "hh-061", "hh-081"]
    /// The level drawn at every tier and animated for the flash count.
    static let largestID: String = "hh-081"
    /// A channel above this value is not background.
    static let blackThreshold: UInt8 = 8
    /// The largest allowed difference between a spiral's mean hue and its role hue, degrees.
    static let hueTolerance: Double = 15
    /// The view edge of the SC-003 band measurement: the phone width of the spec's memory figures (1,290 px), so
    /// the spiral tubes and the glow radius (target pixels) keep their phone proportions.
    static let bandSize: Int = 1290
    /// The least band gain from the glow at tiers with glow (SC-003).
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the spiral silhouettes, pixels.
    static let bandRadius: Int = 4
    /// The distance beyond which a pixel counts as far background, pixels.
    static let farRadius: Int = 16
    /// The largest mean luminance of the far background.
    static let farLimit: Double = 0.05
    /// A flash swing's least size and the darker state's upper bound (WCAG 2.x general flash).
    static let flashSwing: Double = 0.1
    static let flashDarker: Double = 0.8
    /// The most flashes allowed per region over the 60 ticks.
    static let flashLimit: Int = 3

    /// Mask codes: 0 … 2 spiral index, then ring, volume, marker; background is −1.
    static let backgroundCode: Int = -1
    static let ringCode: Int = 3
    static let volumeCode: Int = 4
    static let markerCode: Int = 5

    /// The role colours normalised by their largest channel, in mask-code order 0 … 4 (white stands for ring and
    /// marker, which share it). The unlit drawing scales a role by its Lambert term, so the ratio identifies it.
    static let chromaticities: [SIMD3<Double>] = {
        let roles: [HelixColorRole] = [.spiral(0), .spiral(1), .spiral(2), .ring, .volume]
        var out: [SIMD3<Double>] = []
        for role in roles {
            let c: SIMD3<Double> = role.linear
            out.append(c / max(c.x, max(c.y, c.z)))
        }
        return out
    }()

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

    /// The three passes of one level and tier, with the class mask.
    struct LitMeasure {
        let id: String
        let tier: Int
        let snapshot: HelixSceneSnapshot
        let mask: [Int]
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: HelixCurriculum) throws -> HelixCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicHelixSceneError.steps("missing level \(id)")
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

    /// `snapshot` with every marker drawn in the volume role (test seam for the mask; meshes unchanged).
    static func markersAsVolumes(_ snapshot: HelixSceneSnapshot) -> HelixSceneSnapshot {
        var parts: [HelixScenePart] = []
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            if part.kind == .marker {
                parts.append(HelixScenePart(kind: part.kind, index: part.index, role: .volume, mesh: part.mesh,
                                            degenerate: part.degenerate))
            } else {
                parts.append(part)
            }
        }
        return HelixSceneSnapshot(levelFingerprint: snapshot.levelFingerprint, steps: snapshot.steps,
                                  spinTick: snapshot.spinTick, tier: snapshot.tier,
                                  detailTier: snapshot.detailTier, parts: parts,
                                  vertexCount: snapshot.vertexCount, drawCalls: snapshot.drawCalls)
    }

    /// The code 0 … 4 of the nearest role chromaticity of every pixel of an unlit still, or −1 for black.
    static func classify(_ image: StillImage) -> [Int] {
        let count: Int = image.width * image.height
        var codes: [Int] = [Int](repeating: backgroundCode, count: count)
        for p in 0..<count {
            let o: Int = p * 4
            guard lit(image.rgba, o) else { continue }
            let c: SIMD3<Double> = SIMD3<Double>(Double(image.rgba[o]), Double(image.rgba[o + 1]),
                                                 Double(image.rgba[o + 2]))
            let n: SIMD3<Double> = c / max(c.x, max(c.y, c.z))
            var best: Int = 0
            var bestDistance: Double = Double.infinity
            for (code, role) in chromaticities.enumerated() {
                let d: SIMD3<Double> = n - role
                let distance: Double = (d * d).sum()
                if distance < bestDistance {
                    bestDistance = distance
                    best = code
                }
            }
            codes[p] = best
        }
        return codes
    }

    /// The class mask: the plain classification, with white pixels that turn volume-red when markers are recoloured
    /// marked as markers.
    static func classMask(plain: [Int], recoloured: [Int]) -> [Int] {
        var mask: [Int] = plain
        for p in 0..<mask.count where plain[p] == ringCode && recoloured[p] == volumeCode {
            mask[p] = markerCode
        }
        return mask
    }

    /// `mask` dilated by a (2 · radius + 1)-pixel square, separably with running counts. Cost: O(size²).
    static func dilate(_ mask: [Bool], size: Int, radius: Int) -> [Bool] {
        var rows: [Bool] = [Bool](repeating: false, count: size * size)
        var prefix: [Int] = [Int](repeating: 0, count: size + 1)
        for y in 0..<size {
            for x in 0..<size { prefix[x + 1] = prefix[x] + (mask[y * size + x] ? 1 : 0) }
            for x in 0..<size {
                let lo: Int = max(0, x - radius)
                let hi: Int = min(size - 1, x + radius)
                rows[y * size + x] = prefix[hi + 1] - prefix[lo] > 0
            }
        }
        var out: [Bool] = [Bool](repeating: false, count: size * size)
        for x in 0..<size {
            for y in 0..<size { prefix[y + 1] = prefix[y] + (rows[y * size + x] ? 1 : 0) }
            for y in 0..<size {
                let lo: Int = max(0, y - radius)
                let hi: Int = min(size - 1, y + radius)
                out[y * size + x] = prefix[hi + 1] - prefix[lo] > 0
            }
        }
        return out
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

    /// The hue of spiral role `index` encoded to sRGB.
    static func roleHue(_ index: Int) -> Double? {
        let l: SIMD3<Double> = HelixColorRole.spiral(index).linear
        return hue(SIMD3<Double>(HelixShading.encode(l.x), HelixShading.encode(l.y), HelixShading.encode(l.z)))
    }

    /// The spiral indices of `snapshot`'s spiral parts, ascending.
    static func spiralIndices(_ snapshot: HelixSceneSnapshot) -> [Int] {
        var indices: [Int] = []
        for part in snapshot.parts where part.kind == .spiral {
            if case .spiral(let index) = part.role { indices.append(min(max(index, 0), 2)) }
        }
        return indices.sorted()
    }

    /// Draws `entry` at its witness setting, tick 0 and `tier`: the two unlit mask passes, the lit drawing without
    /// glow and the presentation scene with glow, all on one host at `size` × `size`.
    static func measure(_ entry: HelixCurriculumEntry, tier: Int,
                        size: Int = HarmonicHelixLitStillTests.size) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: 0, tier: tier)
        let look: HelixLook = try HelixLookTable.standard.look(tier: tier)
        let camera: OrbitCamera = HelixSceneFraming.camera(snapshot)

        let plainDrawing: HarmonicHelixGeometryDrawing = HarmonicHelixGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: plainDrawing)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plainDrawing.failureReason == nil, "\(label): \(plainDrawing.failureReason ?? "")")

        let recolouredDrawing: HarmonicHelixGeometryDrawing =
            HarmonicHelixGeometryDrawing(snapshot: markersAsVolumes(snapshot))
        host.replaceScene(recolouredDrawing)
        let recoloured: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(recolouredDrawing.failureReason == nil, "\(label): \(recolouredDrawing.failureReason ?? "")")

        let litDrawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                          camera: camera)
        host.replaceScene(litDrawing)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(litDrawing.fallbackReason == nil, "\(label): \(litDrawing.fallbackReason ?? "")")

        let presentation: RenderScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look,
                                                                         camera: camera, reduceFlashing: false)
        host.replaceScene(presentation)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        if let effect = presentation as? EffectScene {
            #expect(effect.lastError == nil, "\(label): \(String(describing: effect.lastError))")
        }
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        finish(host, label)

        let mask: [Int] = classMask(plain: classify(plain), recoloured: classify(recoloured))
        return LitMeasure(id: id, tier: tier, snapshot: snapshot, mask: mask, withoutGlow: withoutGlow,
                          withGlow: withGlow)
    }

    /// SC-002 luminance order on the glowing still: spiral > ring > volume > background, absent classes skipped.
    static func checkOrder(_ m: LitMeasure) {
        let names: [String] = ["spiral", "ring", "volume", "background"]
        var sums: [Double] = [0, 0, 0, 0]
        var counts: [Int] = [0, 0, 0, 0]
        for p in 0..<m.mask.count {
            let code: Int = m.mask[p]
            var slot: Int = -1
            if code >= 0 && code <= 2 { slot = 0 }
            if code == ringCode { slot = 1 }
            if code == volumeCode { slot = 2 }
            if code == backgroundCode { slot = 3 }
            guard slot >= 0 else { continue }
            sums[slot] += luminance(m.withGlow.rgba, p * 4)
            counts[slot] += 1
        }
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        for slot in 0..<4 where counts[slot] > 0 {
            let mean: Double = sums[slot] / Double(counts[slot])
            present.append((names[slot], mean))
            line += " \(names[slot])=\(String(format: "%.4f", mean))/\(counts[slot])"
        }
        print(line)
        #expect(counts[0] > 0, "\(m.id): no spiral pixel")
        #expect(counts[3] > 0, "\(m.id): no background pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// SC-002 hue: each spiral's mean sRGB-encoded colour on the glowing still within 15° of its role hue.
    static func checkHue(_ m: LitMeasure) {
        for index in spiralIndices(m.snapshot) {
            var sum: SIMD3<Double> = .zero
            var count: Int = 0
            for p in 0..<m.mask.count where m.mask[p] == index {
                let o: Int = p * 4
                sum += SIMD3<Double>(Double(m.withGlow.rgba[o]), Double(m.withGlow.rgba[o + 1]),
                                     Double(m.withGlow.rgba[o + 2])) / 255
                count += 1
            }
            #expect(count > 0, "\(m.id) tier \(m.tier): spiral \(index) has no visible pixel")
            guard count > 0 else { continue }
            let mean: SIMD3<Double> = sum / Double(count)
            let measured: Double? = hue(mean)
            let wanted: Double? = roleHue(index)
            guard let measured, let wanted else {
                Issue.record("\(m.id) tier \(m.tier): spiral \(index) mean \(mean) has no hue")
                continue
            }
            let distance: Double = hueDistance(measured, wanted)
            print("PROBE lit-hue \(m.id) tier=\(m.tier) spiral=\(index) hue=\(String(format: "%.2f", measured)) "
                  + "role=\(String(format: "%.2f", wanted)) pixels=\(count)")
            #expect(distance <= hueTolerance, "\(m.id) tier \(m.tier): spiral \(index) hue off by \(distance)°")
        }
    }

    /// SC-003: the band gain (glow minus no glow, mean linear luminance of the 4-px band outside the spirals that
    /// is background in the mask) and the far background's mean luminance with glow, with their pixel counts.
    static func glowStatistics(_ m: LitMeasure) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let size: Int = m.withGlow.width
        let count: Int = size * size
        var spiral: [Bool] = [Bool](repeating: false, count: count)
        var parts: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count {
            spiral[p] = m.mask[p] >= 0 && m.mask[p] <= 2
            parts[p] = m.mask[p] != backgroundCode
        }
        let near: [Bool] = dilate(spiral, size: size, radius: bandRadius)
        let reach: [Bool] = dilate(parts, size: size, radius: farRadius)
        var withSum: Double = 0
        var withoutSum: Double = 0
        var band: Int = 0
        var farSum: Double = 0
        var farCount: Int = 0
        for p in 0..<count {
            if near[p] && !parts[p] {
                withSum += luminance(m.withGlow.rgba, p * 4)
                withoutSum += luminance(m.withoutGlow.rgba, p * 4)
                band += 1
            }
            if !reach[p] {
                farSum += luminance(m.withGlow.rgba, p * 4)
                farCount += 1
            }
        }
        let gain: Double = band > 0 ? (withSum - withoutSum) / Double(band) : 0
        let far: Double = farCount > 0 ? farSum / Double(farCount) : 0
        print("PROBE glow-band \(m.id) tier=\(m.tier) size=\(size) gain=\(String(format: "%.5f", gain)) band=\(band) "
              + "background=\(String(format: "%.5f", far)) far=\(farCount)")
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

    /// The lit drawing inside a presentation scene, when the scene is the shared effect wrapper around it.
    static func litDrawing(in scene: RenderScene) -> HarmonicHelixLitDrawing? {
        if let drawing = scene as? HarmonicHelixLitDrawing { return drawing }
        guard let effect = scene as? EffectScene else { return nil }
        return effect.content as? HarmonicHelixLitDrawing
    }

    // MARK: - T-R03G0105-010, T-R03G0105-017 (SC-002, SC-003, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        for id in Self.stillIDs {
            let entry: HelixCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkHue(m)
            let phone: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(phone)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no background farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far background luminance \(stats.far)")

            let png: Data = try StillImageEncoder.pngData(m.withGlow)
            print("PROBE lit-still \(id) sha256=\(StableHash.sha256Hex([UInt8](png)))")
            if let folder, !folder.isEmpty {
                let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try png.write(to: directory.appendingPathComponent("\(id).png"))
            }
        }
    }

    // MARK: - T-R03G0105-013 (US3 AC1, SC-003 tier 3)

    @Test func tiersKeepTheRoleHue() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        for tier in 0...3 {
            let m: LitMeasure = try Self.measure(entry, tier: tier)
            Self.checkHue(m)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(m)
            #expect(stats.band > 0, "tier \(tier): the band holds no pixel")
            if tier == 3 {
                #expect(abs(stats.gain) < Self.bandUnchanged, "tier 3: band changed by \(stats.gain)")
            }
        }
    }

    // MARK: - T-R03G0105-010 flashes (SC-004, research D8)

    @Test func spinDoesNotFlash() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        var cache: HelixSceneCache = HelixSceneCache(level: entry.level)
        let first: HelixSceneSnapshot = try cache.snapshot(steps: entry.target, spinTick: 0, tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let camera: OrbitCamera = HelixSceneFraming.camera(first)
        let scene: RenderScene = HarmonicHelixPresentation.scene(snapshot: first, look: look, camera: camera,
                                                                  reduceFlashing: false)
        let drawing: HarmonicHelixLitDrawing? = Self.litDrawing(in: scene)
        let host: RenderHost = try RenderHost(scene: scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for tick in 0..<Self.flashTicks {
            if tick > 0 {
                let snapshot: HelixSceneSnapshot = try cache.snapshot(steps: entry.target, spinTick: tick, tier: 0)
                if let drawing {
                    drawing.update(snapshot: snapshot)
                } else {
                    let next: RenderScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look,
                                                                             camera: camera, reduceFlashing: false)
                    host.replaceScene(next)
                }
            }
            let image: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                             time: Double(tick) / 60)
            Self.appendRegionMeans(image, to: &series)
        }
        if let drawing {
            #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        }
        Self.finish(host, "flashes")

        var worst: Int = 0
        var worstRegion: Int = 0
        for (region, values) in series.enumerated() {
            #expect(values.count == Self.flashTicks, "region \(region): \(values.count) samples")
            let flashes: Int = Self.flashCount(values)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE flashes max=\(worst) region=\(worstRegion) regions=\(series.count) ticks=\(Self.flashTicks)")
        #expect(worst <= Self.flashLimit, "region \(worstRegion) flashes \(worst) times")
    }

    // MARK: - T-R03G0105-016 (SC-007, US4 AC2)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry("hh-041", in: curriculum)
        let play: HarmonicHelixPlay = HarmonicHelixPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(play.level, steps: play.state.steps,
                                                                                spinTick: 0, tier: 0)
        let digestBefore: String = snapshot.digest
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let scene: RenderScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look,
                                                                  camera: HelixSceneFraming.camera(snapshot),
                                                                  reduceFlashing: false)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        Self.finish(host, "play")
        let again: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(play.level, steps: play.state.steps,
                                                                             spinTick: 0, tier: 0)
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheUnlitScene() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry("hh-021", in: curriculum)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: 0, tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
        drawing.failProgramForTesting = true
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.fallbackReason != nil, "a forced program failure reports a reason")
        #expect(host.lastError == nil, "the host keeps presenting")
        var litPixels: Int = 0
        for p in 0..<(image.width * image.height) where Self.lit(image.rgba, p * 4) {
            litPixels += 1
        }
        print("PROBE lit-fallback \(entry.level.id) lit=\(litPixels) reason=\(drawing.fallbackReason ?? "nil")")
        #expect(litPixels > 0, "the unlit fallback draws the scene, not an empty frame")
        Self.finish(host, "fallback")
    }

    @Test func releaseRebuildsTheSamePixels() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry("hh-001", in: curriculum)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: 0, tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let drawing: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                       camera: HelixSceneFraming.camera(snapshot))
        let host: RenderHost = try RenderHost(scene: drawing)
        let first: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(rebuilt == first, "the frame after releaseGPU equals the first frame")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        Self.finish(host, "release")
    }

    // MARK: - T-R03G0105-024 (FR-R03G0105-005, US2 AC3)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let reduced: EffectScene = HarmonicHelixPresentation.scene(
            snapshot: full.snapshot, look: look, camera: HelixSceneFraming.camera(full.snapshot), reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.bandSize, height: Self.bandSize, time: 0)
        #expect(reduced.lastError == nil, "\(String(describing: reduced.lastError))")
        let order: [String] = reduced.renderer?.lastOrder ?? []
        #expect(order.contains(EffectScene.flashLimitPassID), "the limiter runs: \(order)")
        Self.finish(host, "reduce-flashing")
        let halved: LitMeasure = LitMeasure(id: full.id, tier: 0, snapshot: full.snapshot, mask: full.mask,
                                            withoutGlow: full.withoutGlow, withGlow: image)
        let base: Double = Self.glowStatistics(full).gain
        let gain: Double = Self.glowStatistics(halved).gain
        let ratio: Double = base > 0 ? gain / base : 0
        print("PROBE reduce-flashing \(full.id) gain=\(String(format: "%.5f", gain)) "
              + "full=\(String(format: "%.5f", base)) ratio=\(String(format: "%.3f", ratio)) "
              + "passes=\(order.joined(separator: ","))")
        #expect(ratio >= 0.3 && ratio <= 0.7, "band gain ratio \(ratio) with Reduce Flashing")
    }

    // MARK: - T-R03G0105-025 (FR-R03G0105-010)

    @Test func presentationSurvivesContextLossResizeAndMemoryWarning() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry("hh-001", in: curriculum)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                                spinTick: 0, tier: 0)
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let scene: EffectScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look,
                                                                 camera: HelixSceneFraming.camera(snapshot),
                                                                 reduceFlashing: false)
        let drawing: HarmonicHelixLitDrawing? = HarmonicHelixPresentation.litDrawing(of: scene)
        #expect(drawing != nil, "the presentation holds the lit drawing")
        let host: RenderHost = try RenderHost(scene: scene)
        let first: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(drawing?.gpuParts == 0, "the memory warning releases the lit renderers")
        let afterWarning: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterWarning == first, "the frame after the memory warning")

        let small: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        #expect(small.width == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterResize == first, "the frame after a resize and back")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context generation")
        let afterRecreate: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterRecreate == first, "the frame on the new context")
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing?.fallbackReason == nil, "\(drawing?.fallbackReason ?? "")")
        print("PROBE lit-lifecycle warning=\(afterWarning == first) resize=\(afterResize == first) "
              + "context=\(afterRecreate == first)")
        Self.finish(host, "lifecycle")
    }

    // MARK: - T-R03G0105-026 (contracts/look.md update, setLook)

    @Test func updateAndTierStepsRebuildOnlyWhatChanged() throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try Self.entry("hh-021", in: curriculum)
        var turned: [Int] = entry.target
        turned[0] = (turned[0] + 1) % entry.level.dials[0].steps
        let before: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: entry.target,
                                                                              spinTick: 0, tier: 0)
        let after: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(entry.level, steps: turned,
                                                                             spinTick: 0, tier: 0)
        var changed: Int = 0
        for part in after.parts {
            let old = before.parts.first { $0.kind == part.kind && $0.index == part.index }
            if old?.mesh != part.mesh { changed += 1 }
        }
        #expect(changed > 0, "a dial turn changes a part")

        let scene: EffectScene = HarmonicHelixPresentation.scene(snapshot: before,
                                                                 look: try HelixLookTable.standard.look(tier: 0),
                                                                 camera: HelixSceneFraming.camera(before),
                                                                 reduceFlashing: false)
        guard let drawing = HarmonicHelixPresentation.litDrawing(of: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.partBuilds == before.parts.count)
        drawing.update(snapshot: after)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.partBuilds == before.parts.count + changed, "only the changed parts are rebuilt")
        let builds: Int = drawing.partBuilds
        for tier in [2, 3, 0] {
            HarmonicHelixPresentation.apply(try HelixLookTable.standard.look(tier: tier), reduceFlashing: false,
                                            to: scene)
            _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.partBuilds == builds, "tier \(tier) rebuilds no part")
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-rebuilds parts=\(before.parts.count) changed=\(changed) total=\(drawing.partBuilds)")
        Self.finish(host, "rebuilds")
    }
}
#endif
