// RippleClockworkStillTests — feature R03-G02-04 T-R03G0204-013 (agent C) (FR-R03G0204-011; SC-R03G0204-006; US5;
// research D6; contracts/scene.md). Real GL stills of the compiled scene, drawn off screen through
// `RenderHost.renderOffscreen` with `RippleClockworkGeometryDrawing`:
//   - stillsMatchTheCPUCoverage: rc-001, rc-021, rc-041, rc-061 and rc-081 at their witness target, tick 0, tier 0,
//     at 256 × 256. The CPU reference projects every triangle of every part with `projection(aspect: 1) · view()` of
//     `ClockSceneFraming.camera` and fills the pixels whose centres lie inside (rows top-down, like `StillImage`).
//     At least 95 % of the mask's pixels have a non-black pixel (a channel above 8) within 1 px (3 × 3), and at
//     most 2 % of the pixels outside the mask dilated by 1 px are non-black (tubes and rings are thin at this
//     framing). Each still prints `PROBE still <id> <runtime> sha256=<hex>` (the SHA-256 of its PNG bytes) and, when
//     `VC_WRITE_STILLS` names a folder, is written there as <id>.png.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part and its pixels equal the first frame's.
//   - updateRebuildsOnlyChangedParts: tick 0 → 37 changes only gear rings and the particle marker; the path, node and
//     volume renderers are the same objects after the update, only the changed parts are rebuilt, and the frame
//     equals a full rebuild's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import RippleClockworkExperience

@Suite(.serialized) @MainActor struct RippleClockworkStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["rc-001", "rc-021", "rc-041", "rc-061", "rc-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must be non-black, in percent.
    static let coveredPercent: Int = 95
    /// The largest fraction of empty pixels that may be non-black, in percent.
    static let emptyPercent: Int = 2
    /// The tick of the update test (the scene tests' second tick, US1 AC2).
    static let movedTick: Int = 37

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ClockCurriculum) throws -> ClockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw RippleClockworkSceneError.settings("missing level \(id)")
    }

    /// The scene of `entry` at its witness target, tick `tick`, tier 0.
    static func scene(_ entry: ClockCurriculumEntry, tick: Int = 0) throws -> ClockSceneSnapshot {
        try RippleClockworkSceneCompiler.compile(entry.level, settings: entry.target, tick: tick, tier: 0)
    }

    /// One 256 × 256 offscreen frame of the host's scene.
    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// Whether the pixel at byte offset `offset` has a channel above the black threshold.
    static func lit(_ rgba: [UInt8], _ offset: Int) -> Bool {
        rgba[offset] > blackThreshold || rgba[offset + 1] > blackThreshold || rgba[offset + 2] > blackThreshold
    }

    /// Destroys `host` and checks that no GPU object leaked.
    static func finish(_ host: RenderHost) {
        host.destroy()
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }

    /// The signed doubled area of (a, b, p): positive when p lies left of a → b.
    static func edge(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, _ px: Double, _ py: Double) -> Double {
        (bx - ax) * (py - ay) - (by - ay) * (px - ax)
    }

    /// The CPU coverage of `snapshot` at `size` × `size`, rows top-down: every triangle of every part projected with
    /// the framing camera at aspect 1 and filled where a pixel centre lies inside (edges included, either winding).
    static func coverageMask(_ snapshot: ClockSceneSnapshot, size: Int) -> [Bool] {
        let camera: OrbitCamera = ClockSceneFraming.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let scale: Double = Double(size)
        var mask: [Bool] = [Bool](repeating: false, count: size * size)
        for part in snapshot.parts {
            let mesh: Mesh = part.mesh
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
                        let inside: Bool = area > 0 ? (w0 >= 0 && w1 >= 0 && w2 >= 0)
                                                    : (w0 <= 0 && w1 <= 0 && w2 <= 0)
                        if inside { mask[(size - 1 - j) * size + i] = true }
                        i += 1
                    }
                    j += 1
                }
            }
        }
        return mask
    }

    /// `mask` eroded (`all` true: every pixel of the 3 × 3 neighbourhood set, outside counts as unset) or dilated
    /// (`all` false: any pixel of the neighbourhood set, outside ignored).
    static func morph(_ mask: [Bool], size: Int, all: Bool) -> [Bool] {
        var out: [Bool] = [Bool](repeating: false, count: size * size)
        for y in 0..<size {
            for x in 0..<size {
                var result: Bool = all
                for dy in -1...1 {
                    for dx in -1...1 {
                        let nx: Int = x + dx
                        let ny: Int = y + dy
                        let inBounds: Bool = nx >= 0 && nx < size && ny >= 0 && ny < size
                        let set: Bool = inBounds && mask[ny * size + nx]
                        if all, !set { result = false }
                        if !all, set { result = true }
                    }
                }
                out[y * size + x] = result
            }
        }
        return out
    }

    /// The parts of two snapshots of one level whose meshes differ, as (kind, index); nil if the part lists disagree.
    static func changedParts(_ before: ClockSceneSnapshot,
                             _ after: ClockSceneSnapshot) -> [RippleClockworkGeometryDrawing.PartKey]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [RippleClockworkGeometryDrawing.PartKey] = []
        for i in 0..<before.parts.count {
            let old: ClockScenePart = before.parts[i]
            let new: ClockScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh {
                changed.append(RippleClockworkGeometryDrawing.PartKey(kind: new.kind, index: new.index))
            }
        }
        return changed
    }

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: ClockCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: ClockSceneSnapshot = try Self.scene(entry)
            let drawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason == nil, "\(id): \(drawing.failureReason ?? "")")
            #expect(drawing.gpuParts == snapshot.parts.count, "\(id)")
            Self.finish(host)
            #expect(image.width == size && image.height == size, "\(id)")

            let mask: [Bool] = Self.coverageMask(snapshot, size: size)
            let dilated: [Bool] = Self.morph(mask, size: size, all: false)
            var litImage: [Bool] = [Bool](repeating: false, count: size * size)
            for p in 0..<(size * size) { litImage[p] = Self.lit(image.rgba, p * 4) }
            // A covered pixel counts as drawn when a lit pixel lies within 1 px (3 × 3), so thin tubes and rings are
            // judged fairly despite the runtimes' rasterization rules (research D6).
            let litNear: [Bool] = Self.morph(litImage, size: size, all: false)
            var coveredCount: Int = 0
            var coveredLit: Int = 0
            var emptyCount: Int = 0
            var emptyLit: Int = 0
            for p in 0..<(size * size) {
                if mask[p] {
                    coveredCount += 1
                    if litNear[p] { coveredLit += 1 }
                } else if !dilated[p] {
                    emptyCount += 1
                    if litImage[p] { emptyLit += 1 }
                }
            }
            print("PROBE still-coverage \(id) \(runtime) covered \(coveredLit)/\(coveredCount) "
                  + "stray \(emptyLit)/\(emptyCount)")
            #expect(coveredCount > 0, "\(id): the CPU projection covers no pixel")
            #expect(coveredLit * 100 >= coveredCount * Self.coveredPercent,
                    "\(id): \(coveredLit) of \(coveredCount) covered pixels are non-black")
            #expect(emptyLit * 100 <= emptyCount * Self.emptyPercent,
                    "\(id): \(emptyLit) of \(emptyCount) empty pixels are non-black")

            let png: Data = try StillImageEncoder.pngData(image)
            print("PROBE still \(id) \(runtime) sha256=\(StableHash.sha256Hex([UInt8](png)))")
            if let folder, !folder.isEmpty {
                let directory: URL = URL(fileURLWithPath: folder, isDirectory: true)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                try png.write(to: directory.appendingPathComponent("\(id).png"))
            }
        }
    }

    @Test func releaseAndRebuild() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-001", in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        let parts: Int = snapshot.parts.count
        let drawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        #expect(drawing.gpuParts == 0, "nothing is built before the first frame")
        let first: StillImage = try Self.still(host)
        #expect(drawing.gpuParts == parts)
        #expect(drawing.partBuilds == parts)

        drawing.releaseGPU()
        #expect(drawing.gpuParts == 0, "releaseGPU")
        let afterRelease: StillImage = try Self.still(host)
        #expect(drawing.gpuParts == parts)
        #expect(afterRelease == first, "the rebuilt frame after releaseGPU")

        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
        #expect(drawing.gpuParts == 0, "memory warning")
        let afterWarning: StillImage = try Self.still(host)
        #expect(drawing.gpuParts == parts)
        #expect(afterWarning == first, "the rebuilt frame after the memory warning")

        let generation: Int = host.generation
        host.recreateContext()
        #expect(host.generation != generation, "a new context generation")
        #expect(drawing.gpuParts == 0, "context recreation")
        let afterRecreate: StillImage = try Self.still(host)
        #expect(drawing.gpuParts == parts)
        #expect(afterRecreate == first, "the rebuilt frame on the new context")
        #expect(drawing.partBuilds == parts * 4)
        #expect(drawing.failureReason == nil)
        Self.finish(host)
    }

    @Test func updateRebuildsOnlyChangedParts() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-041", in: curriculum)
        let before: ClockSceneSnapshot = try Self.scene(entry, tick: 0)
        let after: ClockSceneSnapshot = try Self.scene(entry, tick: Self.movedTick)
        let changed: [RippleClockworkGeometryDrawing.PartKey]? = Self.changedParts(before, after)
        guard let changed else {
            Issue.record("a tick change changed the part list")
            return
        }
        #expect(changed.contains(RippleClockworkGeometryDrawing.PartKey(kind: .particle, index: 0)),
                "the particle marker moves")
        for key in changed {
            let allowed: Bool = key.kind == .gear || key.kind == .particle
            #expect(allowed, "unexpected change of \(key.kind.rawValue) \(key.index)")
        }

        let drawing: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: before)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count)
        var kept: [(ClockScenePart, MeshRenderer)] = []
        for part in before.parts where part.kind == .path || part.kind == .node || part.kind == .volume {
            guard let renderer = drawing.renderer(part.kind, part.index) else {
                Issue.record("no renderer for \(part.kind.rawValue) \(part.index)")
                continue
            }
            kept.append((part, renderer))
        }
        #expect(!kept.isEmpty, "the level has a path")

        drawing.update(after)
        let updated: StillImage = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + changed.count, "only the changed parts are rebuilt")
        #expect(drawing.gpuParts == after.parts.count)
        for (part, renderer) in kept {
            let now: MeshRenderer? = drawing.renderer(part.kind, part.index)
            #expect(now === renderer, "the \(part.kind.rawValue) \(part.index) renderer is kept")
        }
        drawing.update(after)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + changed.count, "an equal snapshot rebuilds nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try Self.still(host)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.failureReason == nil)
        Self.finish(host)
    }

    @Test func failureDrawsNothingPartial() throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try Self.entry("rc-021", in: curriculum)
        let snapshot: ClockSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: RippleClockworkGeometryDrawing = RippleClockworkGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, RippleClockworkGeometryDrawing)] = [("setup", setupFailure), ("build", buildFailure)]
        for (name, drawing) in cases {
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason != nil, "\(name): the reason is reported")
            #expect(drawing.gpuParts == 0, "\(name): nothing is held")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            var litPixels: Int = 0
            for p in 0..<(image.width * image.height) where Self.lit(image.rgba, p * 4) {
                litPixels += 1
            }
            #expect(litPixels == 0, "\(name): \(litPixels) pixels are not the clear colour")
            Self.finish(host)
        }
    }
}
#endif
