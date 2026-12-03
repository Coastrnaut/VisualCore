// RippleClockworkLitStillTests — feature R03-G02-05 T-R03G0205-018, T-R03G0205-019, T-R03G0205-022,
// T-R03G0205-023 (agent E) (FR-R03G0205-005, 006, 007, 010, 011, 012; SC-R03G0205-002, 004, 005, 007, 008; US1 AC1,
// US3, US4 AC1, US5; research D7, D8; contracts/look.md). Real GL frames of the lit, glowing clockwork.
//
// Per research D7 a level is measured with three draws on one host at one size: (1) the unlit
// `RippleClockworkGeometryDrawing` gives a class per pixel by the nearest role chromaticity (black is background), and
// the ripple sheet's pixels come from the CPU projection of its mesh through `ClockSceneFraming.camera` where (1) shows
// background (the unlit drawing has no sheet); (2) `RippleClockworkLitDrawing` alone (no glow); (3)
// `RippleClockworkPresentation.scene` with the tier's glow.
//   - glowBandAndDarkBackground (T-018; SC-004): rc-001, rc-021, rc-041, rc-061 and rc-081 at tier 0, 1,290 × 1,290 px
//     (the phone width): the 4-px band outside the path silhouette (square dilation minus every part) gains ≥ 0.02
//     mean linear luminance from (2) to (3); background farther than 16 px from every part and outside the sheet stays
//     below 0.05 in (3). Prints `PROBE glow-band`.
//   - tickDoesNotFlash (T-018; SC-005; research D8): 60 consecutive ticks of rc-081 at tier 0, 128 × 128 px; every
//     8 × 8 region's mean linear luminance shows at most 3 flashes. Prints `PROBE flashes`.
//   - reduceFlashingHalvesTheGlowAndLimits (T-018; US3 AC3): rc-081 through the presentation with Reduce Flashing has
//     no `lastError`, runs the flash limiter and keeps 0.3 … 0.7 of the normal band gain. Prints
//     `PROBE reduce-flashing`.
//   - tiersKeepThePathHue (T-019; US4 AC1): rc-081 at tiers 0 … 3 keeps the path hue (HSV hue of the mean sRGB
//     colour of its masked pixels) within 15° of the role hue; tier 3's band changes by < 0.005 (no glow).
//   - tierStepsRebuildOnlyTheSheet (T-019): presentation tier steps 0 → 2 → 3 → 0 recompile no program and rebuild no
//     part renderer except the sheet (its grid changes), with `fallbackReason` nil.
//   - drawingLeavesThePlayUntouched, fallbackDrawsTheUnlitScene, lifecycleRedrawsTheFirstFrame,
//     tickUpdateRebuildsOnlyMovingParts (T-022; SC-007; FR-010, FR-011).
//   - litStillsShowTheLook (T-023; SC-002, SC-008): the five levels at tier 0, target setting, tick 0, 256 × 256 px;
//     mean luminance particle > path > node > gear ring > volume > background (absent classes skipped) and the path hue
//     within 15°; each still prints `PROBE lit-still <id> sha256=<hex>` of its PNG bytes and, when `VC_WRITE_STILLS`
//     names a folder (the runner passes `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>.png.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import RippleClockworkExperience

@Suite(.serialized) @MainActor struct RippleClockworkLitStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The flash-test view edge in pixels (also the resize target of the lifecycle test).
    static let flashSize: Int = 128
    /// The flash-test region edge in pixels.
    static let regionSize: Int = 8
    /// The ticks of the flash test (one second at 60 frames per second).
    static let flashTicks: Int = 60
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["rc-001", "rc-021", "rc-041", "rc-061", "rc-081"]
    /// The level drawn at every tier and animated for the flash count.
    static let largestID: String = "rc-081"
    /// The tick of the update test (the scene tests' second tick).
    static let movedTick: Int = 37
    /// A channel above this value is not background in the unlit mask pass.
    static let blackThreshold: UInt8 = 8
    /// The largest allowed difference between the path's mean hue and its role hue, degrees.
    static let hueTolerance: Double = 15
    /// The view edge of the band measurement: the phone width (1,290 px), so tubes and the glow radius keep their
    /// phone proportions (R03-G01-05 amendment 6).
    static let bandSize: Int = 1290
    /// The least band gain from the glow at tiers with glow.
    static let bandGain: Double = 0.02
    /// The largest band change at tier 3 (no glow).
    static let bandUnchanged: Double = 0.005
    /// The band width outside the path silhouette, pixels.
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

    /// Mask codes: 0 path, 1 particle, 2 node, 3 gear ring, 4 volume (the role order of `roles`), 5 ripple sheet,
    /// −1 background.
    static let pathCode: Int = 0
    static let particleCode: Int = 1
    static let nodeCode: Int = 2
    static let gearCode: Int = 3
    static let volumeCode: Int = 4
    static let sheetCode: Int = 5
    static let backgroundCode: Int = -1

    /// The roles in mask-code order 0 … 4.
    static let roles: [ClockColorRole] = [.path, .particle, .node, .gear, .volume]

    /// The role colours normalised by their largest channel, in mask-code order. The unlit drawing scales a role by
    /// its shading, so the ratio identifies it.
    static let chromaticities: [SIMD3<Double>] = {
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
        let snapshot: ClockSceneSnapshot
        let sheet: ClockRippleSheet
        let mask: [Int]
        let withoutGlow: StillImage
        let withGlow: StillImage
    }

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ClockCurriculum) throws -> ClockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw RippleClockworkSceneError.settings("missing level \(id)")
    }

    /// The scene of `entry` at its target setting, `tick` and `tier`.
    static func scene(_ entry: ClockCurriculumEntry, tick: Int = 0, tier: Int = 0) throws -> ClockSceneSnapshot {
        try RippleClockworkSceneCompiler.compile(entry.level, settings: entry.target, tick: tick, tier: tier)
    }

    /// The ripple sheet of `entry` at its target setting for `snapshot` (same tick) and `look`.
    static func sheet(_ entry: ClockCurriculumEntry, snapshot: ClockSceneSnapshot,
                      look: ClockLook) throws -> ClockRippleSheet {
        try ClockRippleSheet.build(level: entry.level, settings: entry.target, tick: snapshot.tick, look: look,
                                   snapshot: snapshot)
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

    /// The signed doubled area of (a, b, p): positive when p lies left of a → b.
    static func edge(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, _ px: Double, _ py: Double) -> Double {
        (bx - ax) * (py - ay) - (by - ay) * (px - ax)
    }

    /// The CPU coverage of `mesh` at `size` × `size`, rows top-down (like `StillImage`): every triangle projected with
    /// the framing camera of `snapshot` at aspect 1 and filled where a pixel centre lies inside (either winding).
    static func coverage(_ mesh: Mesh, snapshot: ClockSceneSnapshot, size: Int) -> [Bool] {
        let camera: OrbitCamera = ClockSceneFraming.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let scale: Double = Double(size)
        var mask: [Bool] = [Bool](repeating: false, count: size * size)
        var xs: [Double] = []
        var ys: [Double] = []
        var valid: [Bool] = []
        xs.reserveCapacity(mesh.positions.count)
        ys.reserveCapacity(mesh.positions.count)
        valid.reserveCapacity(mesh.positions.count)
        for position in mesh.positions {
            let clip: Vec4 = matrix * Vec4(position, 1)
            let ok: Bool = clip.w > 1e-9
            let w: Double = ok ? clip.w : 1
            xs.append((clip.x / w * 0.5 + 0.5) * scale)
            ys.append((clip.y / w * 0.5 + 0.5) * scale)
            valid.append(ok)
        }
        var t: Int = 0
        while t + 2 < mesh.indices.count {
            let a: Int = Int(mesh.indices[t])
            let b: Int = Int(mesh.indices[t + 1])
            let c: Int = Int(mesh.indices[t + 2])
            t += 3
            guard valid[a], valid[b], valid[c] else { continue }
            let area: Double = edge(xs[a], ys[a], xs[b], ys[b], xs[c], ys[c])
            guard abs(area) > 1e-12 else { continue }
            let minX: Double = max(0, min(xs[a], min(xs[b], xs[c])).rounded(.down))
            let maxX: Double = min(scale - 1, max(xs[a], max(xs[b], xs[c])).rounded(.up))
            let minY: Double = max(0, min(ys[a], min(ys[b], ys[c])).rounded(.down))
            let maxY: Double = min(scale - 1, max(ys[a], max(ys[b], ys[c])).rounded(.up))
            guard minX <= maxX, minY <= maxY else { continue }
            var j: Int = Int(minY)
            while j <= Int(maxY) {
                let py: Double = Double(j) + 0.5
                var i: Int = Int(minX)
                while i <= Int(maxX) {
                    let px: Double = Double(i) + 0.5
                    let w0: Double = edge(xs[b], ys[b], xs[c], ys[c], px, py)
                    let w1: Double = edge(xs[c], ys[c], xs[a], ys[a], px, py)
                    let w2: Double = edge(xs[a], ys[a], xs[b], ys[b], px, py)
                    let inside: Bool = area > 0 ? (w0 >= 0 && w1 >= 0 && w2 >= 0) : (w0 <= 0 && w1 <= 0 && w2 <= 0)
                    if inside { mask[(size - 1 - j) * size + i] = true }
                    i += 1
                }
                j += 1
            }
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

    /// The hue of the path role encoded to sRGB.
    static func pathRoleHue() -> Double? {
        let l: SIMD3<Double> = ClockColorRole.path.linear
        return hue(SIMD3<Double>(encode(l.x), encode(l.y), encode(l.z)))
    }

    /// The lit drawing inside a presentation scene (the shared effect wrapper around it), or the scene itself.
    static func litDrawing(in scene: RenderScene) -> RippleClockworkLitDrawing? {
        if let drawing = scene as? RippleClockworkLitDrawing { return drawing }
        guard let effect = scene as? EffectScene else { return nil }
        return effect.content as? RippleClockworkLitDrawing
    }

    /// Draws `entry` at its target setting, tick 0 and `tier`: the unlit mask pass, the lit drawing without glow and
    /// the presentation scene with glow, all on one host at `size` × `size`; the sheet mask from the CPU projection.
    static func measure(_ entry: ClockCurriculumEntry, tier: Int,
                        size: Int = RippleClockworkLitStillTests.size) throws -> LitMeasure {
        let id: String = entry.level.id
        let label: String = "\(id) tier \(tier)"
        let snapshot: ClockSceneSnapshot = try scene(entry, tick: 0, tier: tier)
        let look: ClockLook = try ClockLookTable.standard.tier(tier)
        let ripple: ClockRippleSheet = try sheet(entry, snapshot: snapshot, look: look)

        let plainDrawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: plainDrawing)
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(plainDrawing.failureReason == nil, "\(label): \(plainDrawing.failureReason ?? "")")

        let litDrawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                              look: look, reduceFlashing: false)
        host.replaceScene(litDrawing)
        let withoutGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(litDrawing.fallbackReason == nil, "\(label): \(litDrawing.fallbackReason ?? "")")

        let presentation: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple,
                                                                               tier: tier, reduceFlashing: false)
        host.replaceScene(presentation)
        let withGlow: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(presentation.lastError == nil, "\(label): \(String(describing: presentation.lastError))")
        #expect(host.lastError == nil, "\(label): \(String(describing: host.lastError))")
        finish(host, label)

        var mask: [Int] = classify(plain)
        let sheetMask: [Bool] = coverage(ripple.mesh, snapshot: snapshot, size: size)
        for p in 0..<mask.count where mask[p] == backgroundCode && sheetMask[p] {
            mask[p] = sheetCode
        }
        return LitMeasure(id: id, tier: tier, snapshot: snapshot, sheet: ripple, mask: mask,
                          withoutGlow: withoutGlow, withGlow: withGlow)
    }

    /// SC-002 luminance order on the glowing still: particle > path > node > gear ring > volume > background, absent
    /// classes skipped (the sheet is not in the order).
    static func checkOrder(_ m: LitMeasure) {
        let names: [String] = ["particle", "path", "node", "gear", "volume", "background"]
        let codes: [Int] = [particleCode, pathCode, nodeCode, gearCode, volumeCode, backgroundCode]
        var sums: [Double] = [Double](repeating: 0, count: codes.count)
        var counts: [Int] = [Int](repeating: 0, count: codes.count)
        for p in 0..<m.mask.count {
            guard let slot = codes.firstIndex(of: m.mask[p]) else { continue }
            sums[slot] += luminance(m.withGlow.rgba, p * 4)
            counts[slot] += 1
        }
        var line: String = "PROBE lit-order \(m.id) tier=\(m.tier)"
        var present: [(String, Double)] = []
        for slot in 0..<codes.count where counts[slot] > 0 {
            let mean: Double = sums[slot] / Double(counts[slot])
            present.append((names[slot], mean))
            line += " \(names[slot])=\(String(format: "%.4f", mean))/\(counts[slot])"
        }
        print(line)
        #expect(counts[1] > 0, "\(m.id): no path pixel")
        #expect(counts[5] > 0, "\(m.id): no background pixel")
        var i: Int = 1
        while i < present.count {
            let brighter: (String, Double) = present[i - 1]
            let darker: (String, Double) = present[i]
            #expect(brighter.1 > darker.1,
                    "\(m.id) tier \(m.tier): \(brighter.0) \(brighter.1) ≤ \(darker.0) \(darker.1)")
            i += 1
        }
    }

    /// SC-002 hue: the path's mean sRGB-encoded colour on the glowing still within 15° of the path role hue.
    static func checkHue(_ m: LitMeasure) {
        var sum: SIMD3<Double> = .zero
        var count: Int = 0
        for p in 0..<m.mask.count where m.mask[p] == pathCode {
            let o: Int = p * 4
            sum += SIMD3<Double>(Double(m.withGlow.rgba[o]), Double(m.withGlow.rgba[o + 1]),
                                 Double(m.withGlow.rgba[o + 2])) / 255
            count += 1
        }
        #expect(count > 0, "\(m.id) tier \(m.tier): the path has no visible pixel")
        guard count > 0 else { return }
        let mean: SIMD3<Double> = sum / Double(count)
        guard let measured = hue(mean), let wanted = pathRoleHue() else {
            Issue.record("\(m.id) tier \(m.tier): path mean \(mean) has no hue")
            return
        }
        let distance: Double = hueDistance(measured, wanted)
        print("PROBE lit-hue \(m.id) tier=\(m.tier) hue=\(String(format: "%.2f", measured)) "
              + "role=\(String(format: "%.2f", wanted)) pixels=\(count)")
        #expect(distance <= hueTolerance, "\(m.id) tier \(m.tier): path hue off by \(distance)°")
    }

    /// SC-004: the band gain of `withGlow` over `m.withoutGlow` (mean linear luminance of the 4-px band outside the
    /// path that is no part), and the far background's mean luminance in `withGlow` (farther than 16 px from every
    /// part and outside the sheet), with their pixel counts.
    static func glowStatistics(_ m: LitMeasure,
                               withGlow: StillImage? = nil) -> (gain: Double, band: Int, far: Double, farCount: Int) {
        let glowing: StillImage = withGlow ?? m.withGlow
        let size: Int = glowing.width
        let count: Int = size * size
        var path: [Bool] = [Bool](repeating: false, count: count)
        var parts: [Bool] = [Bool](repeating: false, count: count)
        for p in 0..<count {
            path[p] = m.mask[p] == pathCode
            parts[p] = m.mask[p] >= pathCode && m.mask[p] <= volumeCode
        }
        let near: [Bool] = dilate(path, size: size, radius: bandRadius)
        let reach: [Bool] = dilate(parts, size: size, radius: farRadius)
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
            if !reach[p] && m.mask[p] == backgroundCode {
                farSum += luminance(glowing.rgba, p * 4)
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

    /// The count of pixels of `image` with a channel above the black threshold.
    static func litPixels(_ image: StillImage) -> Int {
        var count: Int = 0
        for p in 0..<(image.width * image.height) where lit(image.rgba, p * 4) {
            count += 1
        }
        return count
    }

    /// The parts of two snapshots of one level whose meshes differ, as kinds; nil if the part lists disagree.
    static func changedKinds(_ before: ClockSceneSnapshot, _ after: ClockSceneSnapshot) -> [ClockPartKind]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [ClockPartKind] = []
        for i in 0..<before.parts.count {
            let old: ClockScenePart = before.parts[i]
            let new: ClockScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(new.kind) }
        }
        return changed
    }

    // MARK: - T-R03G0205-018 glow band and dark background (SC-004)

    @Test func glowBandAndDarkBackground() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        for id in Self.stillIDs {
            let entry: ClockCurriculumEntry = try Self.entry(id, in: curriculum)
            let phone: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
            let stats: (gain: Double, band: Int, far: Double, farCount: Int) = Self.glowStatistics(phone)
            #expect(stats.band > 0, "\(id): the band holds no pixel")
            #expect(stats.gain >= Self.bandGain, "\(id): band gain \(stats.gain) < \(Self.bandGain)")
            #expect(stats.farCount > 0, "\(id): no background farther than \(Self.farRadius) px")
            #expect(stats.far < Self.farLimit, "\(id): far background luminance \(stats.far)")
        }
    }

    // MARK: - T-R03G0205-018 flashes (SC-005, research D8)

    @Test func tickDoesNotFlash() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        var cache: ClockSceneCache = ClockSceneCache(level: entry.level)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let first: ClockSceneSnapshot = try cache.snapshot(settings: entry.target, tick: 0, tier: 0)
        let firstSheet: ClockRippleSheet = try Self.sheet(entry, snapshot: first, look: look)
        let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: first, sheet: firstSheet, tier: 0,
                                                                        reduceFlashing: false)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let perSide: Int = Self.flashSize / Self.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        for tick in 0..<Self.flashTicks {
            if tick > 0 {
                let snapshot: ClockSceneSnapshot = try cache.snapshot(settings: entry.target, tick: tick, tier: 0)
                let ripple: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot, look: look)
                drawing.update(snapshot: snapshot, sheet: ripple)
            }
            let image: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize,
                                                             time: Double(tick) / 60)
            Self.appendRegionMeans(image, to: &series)
        }
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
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

    // MARK: - T-R03G0205-018 Reduce Flashing (US3 AC3)

    @Test func reduceFlashingHalvesTheGlowAndLimits() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let full: LitMeasure = try Self.measure(entry, tier: 0, size: Self.bandSize)
        let reduced: EffectScene = try RippleClockworkPresentation.scene(snapshot: full.snapshot, sheet: full.sheet,
                                                                          tier: 0, reduceFlashing: true)
        let host: RenderHost = try RenderHost(scene: reduced)
        let image: StillImage = try host.renderOffscreen(width: Self.bandSize, height: Self.bandSize, time: 0)
        #expect(reduced.lastError == nil, "\(String(describing: reduced.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        let order: [String] = reduced.renderer?.lastOrder ?? []
        #expect(order.contains("flashLimit"), "the glow graph's limiter runs: \(order)")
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

    // MARK: - T-R03G0205-019 tiers (US4 AC1)

    @Test func tiersKeepThePathHue() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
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

    @Test func tierStepsRebuildOnlyTheSheet() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry(Self.largestID, in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        let ripple: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot,
                                                      look: try ClockLookTable.standard.tier(0))
        let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                        reduceFlashing: false)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let programs: Int = drawing.programBuilds
        var builds: Int = drawing.rendererBuilds
        #expect(builds == snapshot.parts.count + 1, "every part and the sheet are built once")
        for tier in [2, 3, 0] {
            let look: ClockLook = try ClockLookTable.standard.tier(tier)
            let tierSheet: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot, look: look)
            try RippleClockworkPresentation.apply(tier: tier, reduceFlashing: false, to: scene)
            drawing.update(snapshot: snapshot, sheet: tierSheet)
            _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            #expect(drawing.rendererBuilds == builds + 1, "tier \(tier): only the sheet is rebuilt")
            #expect(drawing.programBuilds == programs, "tier \(tier): no program is recompiled")
            #expect(scene.lastError == nil, "tier \(tier): \(String(describing: scene.lastError))")
            #expect(drawing.fallbackReason == nil, "tier \(tier): \(drawing.fallbackReason ?? "")")
            builds = drawing.rendererBuilds
        }
        print("PROBE lit-tier-steps parts=\(snapshot.parts.count) builds=\(drawing.rendererBuilds) "
              + "programs=\(drawing.programBuilds)")
        Self.finish(host, "tier-steps")
    }

    // MARK: - T-R03G0205-022 (SC-007; FR-010, FR-011)

    @Test func drawingLeavesThePlayUntouched() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-041", in: curriculum)
        let play: RippleClockworkPlay = RippleClockworkPlay(level: entry.level)
        let stateBefore: String = play.state.fingerprint
        let levelBefore: String = play.level.fingerprint
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(play.level,
                                                                                   settings: play.state.settings,
                                                                                   tick: 0, tier: 0)
        let digestBefore: String = snapshot.digest
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try ClockRippleSheet.build(level: play.level, settings: play.state.settings,
                                                                  tick: 0, look: look, snapshot: snapshot)
        let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                        reduceFlashing: false)
        let host: RenderHost = try RenderHost(scene: scene)
        for frame in 0..<10 {
            _ = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: Double(frame) / 60)
        }
        #expect(Self.litDrawing(in: scene)?.fallbackReason == nil, "the lit drawing drew")
        Self.finish(host, "play")
        let again: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(play.level,
                                                                                settings: play.state.settings,
                                                                                tick: 0, tier: 0)
        #expect(play.state.fingerprint == stateBefore, "the play fingerprint is unchanged after 10 lit frames")
        #expect(play.level.fingerprint == levelBefore, "the level fingerprint is unchanged")
        #expect(snapshot.digest == digestBefore, "the drawn snapshot is unchanged")
        #expect(again.digest == digestBefore, "a recompile equals the drawn snapshot")
    }

    @Test func fallbackDrawsTheUnlitScene() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-021", in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot, look: look)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                                look: look, reduceFlashing: false)
        setupFailure.failSetupForTesting = true
        let buildFailure: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                                look: look, reduceFlashing: false)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, RippleClockworkLitDrawing)] = [("program", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            let count: Int = Self.litPixels(image)
            print("PROBE lit-fallback \(entry.level.id) \(name) lit=\(count) reason=\(drawing.fallbackReason ?? "nil")")
            #expect(drawing.fallbackReason != nil, "\(name): a forced failure reports a reason")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(count > 0, "\(name): the unlit fallback draws the scene, not an empty frame")
            Self.finish(host, "fallback \(name)")
        }
    }

    /// T-R03G0205-034 (spec Edge Cases, sheet failure; FR-R03G0205-011): a missing sheet (the caller's refusal) and a
    /// failed sheet build each leave the sheet out with its reason while every part still draws lit; a later valid
    /// sheet brings it back.
    @Test func sheetFailureLeavesOnlyTheSheetOut() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-041", in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let ripple: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot, look: look)

        let full: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple, look: look,
                                                                        reduceFlashing: false)
        let fullHost: RenderHost = try RenderHost(scene: full)
        let withSheet: StillImage = try fullHost.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(full.sheetReason == nil)
        Self.finish(fullHost, "sheet full")

        let missing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: nil, look: look,
                                                                           reduceFlashing: false,
                                                                           sheetReason: "refused by the caller")
        let broken: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: ripple,
                                                                          look: look, reduceFlashing: false)
        broken.failSheetForTesting = true
        var withoutSheet: [StillImage] = []
        let cases: [(String, RippleClockworkLitDrawing)] = [("missing", missing), ("build", broken)]
        for (name, drawing) in cases {
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
            print("PROBE sheet-failure \(name) lit=\(Self.litPixels(image)) reason=\(drawing.sheetReason ?? "nil")")
            #expect(drawing.fallbackReason == nil, "\(name): the parts stay lit, no fallback")
            #expect(drawing.sheetReason != nil, "\(name): the sheet's reason is recorded")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(Self.litPixels(image) > 0, "\(name): the parts draw")
            #expect(image != withSheet, "\(name): the sheet is left out")
            withoutSheet.append(image)
            if name == "missing" {
                drawing.update(snapshot: snapshot, sheet: ripple)
                let recovered: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
                #expect(drawing.sheetReason == nil, "a valid sheet clears the reason")
                #expect(recovered == withSheet, "a valid sheet brings the sheet back")
            }
            Self.finish(host, "sheet \(name)")
        }
        #expect(withoutSheet.count == 2 && withoutSheet[0] == withoutSheet[1], "both failures draw the same frame")
    }

    @Test func lifecycleRedrawsTheFirstFrame() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-001", in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        let ripple: ClockRippleSheet = try Self.sheet(entry, snapshot: snapshot,
                                                      look: try ClockLookTable.standard.tier(0))
        let scene: EffectScene = try RippleClockworkPresentation.scene(snapshot: snapshot, sheet: ripple, tier: 0,
                                                                        reduceFlashing: false)
        guard let drawing = Self.litDrawing(in: scene) else {
            Issue.record("the presentation holds no lit drawing")
            return
        }
        let host: RenderHost = try RenderHost(scene: scene)
        let first: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(Self.litPixels(first) > 0, "the first frame shows the scene")

        drawing.releaseGPU()
        let afterRelease: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterRelease == first, "the frame after releaseGPU")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context generation")
        let afterRecreate: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterRecreate == first, "the frame on the new context")

        let small: StillImage = try host.renderOffscreen(width: Self.flashSize, height: Self.flashSize, time: 0)
        #expect(small.width == Self.flashSize && small.height == Self.flashSize, "the resized frame")
        let afterResize: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterResize == first, "the frame after a resize to 128 px and back")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        let afterWarning: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(afterWarning == first, "the frame after the memory warning")

        #expect(scene.lastError == nil, "\(String(describing: scene.lastError))")
        #expect(host.lastError == nil, "\(String(describing: host.lastError))")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-lifecycle release=\(afterRelease == first) context=\(afterRecreate == first) "
              + "resize=\(afterResize == first) warning=\(afterWarning == first)")
        Self.finish(host, "lifecycle")
    }

    @Test func tickUpdateRebuildsOnlyMovingParts() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-041", in: curriculum)
        let look: ClockLook = try ClockLookTable.standard.tier(0)
        let before: ClockSceneSnapshot = try Self.scene(entry, tick: 0)
        let after: ClockSceneSnapshot = try Self.scene(entry, tick: Self.movedTick)
        let beforeSheet: ClockRippleSheet = try Self.sheet(entry, snapshot: before, look: look)
        let afterSheet: ClockRippleSheet = try Self.sheet(entry, snapshot: after, look: look)
        guard let changed = Self.changedKinds(before, after) else {
            Issue.record("a tick change changed the part list")
            return
        }
        #expect(changed.contains(.particle), "the particle moves")
        for kind in changed {
            #expect(kind == .gear || kind == .particle, "unexpected change of \(kind.rawValue)")
        }
        #expect(beforeSheet.mesh != afterSheet.mesh, "the ripple sheet moves with the tick")

        let drawing: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: before, sheet: beforeSheet,
                                                                           look: look, reduceFlashing: false)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        let programs: Int = drawing.programBuilds
        let first: Int = drawing.rendererBuilds
        #expect(first == before.parts.count + 1, "every part and the sheet are built once")

        drawing.update(snapshot: after, sheet: afterSheet)
        let updated: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.rendererBuilds == first + changed.count + 1,
                "only the gear rings, the particle and the sheet are rebuilt")
        #expect(drawing.programBuilds == programs, "an update recompiles no program")
        let afterUpdate: Int = drawing.rendererBuilds
        drawing.update(snapshot: after, sheet: afterSheet)
        _ = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(drawing.rendererBuilds == afterUpdate, "an equal snapshot and sheet rebuild nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try host.renderOffscreen(width: Self.size, height: Self.size, time: 0)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.fallbackReason == nil, "\(drawing.fallbackReason ?? "")")
        print("PROBE lit-rebuilds parts=\(before.parts.count) changed=\(changed.count) total=\(drawing.rendererBuilds)")
        Self.finish(host, "rebuilds")
    }

    // MARK: - T-R03G0205-023 stills (SC-002, SC-008)

    @Test func litStillsShowTheLook() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        for id in Self.stillIDs {
            let entry: ClockCurriculumEntry = try Self.entry(id, in: curriculum)
            let m: LitMeasure = try Self.measure(entry, tier: 0)
            #expect(m.withGlow.width == Self.size && m.withGlow.height == Self.size, "\(id)")
            Self.checkOrder(m)
            Self.checkHue(m)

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
