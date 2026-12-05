// ColorAlchemySpiresStillTests — feature R03-G05-04 T-R03G0504-017 (agent D) (FR-R03G0504-011;
// SC-R03G0504-006; spec clarification 5 (colour roles); research D10; contracts/scene.md). Real GL stills of the
// compiled scene, drawn off screen through `RenderHost.renderOffscreen` with `ColorAlchemySpiresGeometryDrawing`:
//   - stillsMatchTheCPUCoverage: cas-001, cas-021, cas-041, cas-061 and cas-081 at their curriculum target stacks,
//     tier 0, at 256 × 256. The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under
//     `projection(aspect: 1) · view()` of `ColorAlchemySpiresSceneCompiler.camera`; its `ratios(lit:)` must give
//     drawn ≥ 0.95 (covered pixels with a non-black pixel, a channel above 8, within 1 px) and stray ≤ 0.02
//     (non-black pixels outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime>
//     sha256=<hex>` (the SHA-256 of its PNG bytes) and, when `VC_WRITE_STILLS` names a folder (by convention
//     docs/apps/color-alchemy-spires/stills/<runtime>/), is written there as <id>.png.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part and its pixels equal the first frame's.
//   - updateRebuildsOnlyChangedParts: lifting the top disc of one plinth (a plinth whose target stack is not empty)
//     changes only that cell's part and the tray part; every other renderer is the same object after the update, only
//     those two parts are rebuilt, and the frame equals a full rebuild's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import ColorAlchemySpiresExperience

/// A still level missing from the curriculum.
struct MissingSpireLevel: Error, Sendable {
    /// The level id that was not found.
    let id: String
}

@Suite(.serialized) @MainActor struct ColorAlchemySpiresStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["cas-001", "cas-021", "cas-041", "cas-061", "cas-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must have a non-black pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be non-black.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: SpireCurriculum) throws -> SpireCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingSpireLevel(id: id)
    }

    /// The scene of `entry` at `stacks` (its target when nil), tier 0.
    static func scene(_ entry: SpireCurriculumEntry, stacks: SpireStacks? = nil) throws -> SpireSceneSnapshot {
        try ColorAlchemySpiresSceneCompiler.compile(entry.level, stacks: stacks ?? entry.target, tier: 0)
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

    /// The CPU coverage of `snapshot` at `size` × `size` under the framing camera at aspect 1 (rows top down).
    static func coverage(_ snapshot: SpireSceneSnapshot, size: Int) -> ProjectedCoverage {
        let camera: OrbitCamera = ColorAlchemySpiresSceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var meshes: [Mesh] = []
        meshes.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts { meshes.append(part.mesh) }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    /// The parts of two snapshots of one level whose meshes differ; nil if the part lists disagree.
    static func changedParts(_ before: SpireSceneSnapshot, _ after: SpireSceneSnapshot) -> [SpirePartKey]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [SpirePartKey] = []
        for i in 0..<before.parts.count {
            let old: SpireScenePart = before.parts[i]
            let new: SpireScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(SpirePartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// The first still level with a plinth whose target stack holds a disc, and that cell.
    static func stackedPlinth(in curriculum: SpireCurriculum) throws -> (SpireCurriculumEntry, Int)? {
        let order: [String] = ["cas-041", "cas-021", "cas-061", "cas-081", "cas-001"]
        for id in order {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let cellCount: Int = min(entry.level.cells.count, entry.target.cells.count)
            for cell in 0..<cellCount where entry.level.cells[cell].kind == .plinth {
                if !entry.target.cells[cell].isEmpty { return (entry, cell) }
            }
        }
        return nil
    }

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: SpireCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: SpireSceneSnapshot = try Self.scene(entry)
            let drawing: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason == nil, "\(id): \(drawing.failureReason ?? "")")
            #expect(drawing.gpuParts == snapshot.parts.count, "\(id)")
            Self.finish(host)
            #expect(image.width == size && image.height == size, "\(id)")

            let mask: ProjectedCoverage = Self.coverage(snapshot, size: size)
            var litImage: [Bool] = [Bool](repeating: false, count: size * size)
            for p in 0..<(size * size) { litImage[p] = Self.lit(image.rgba, p * 4) }
            let ratios: (drawn: Double, stray: Double) = mask.ratios(lit: litImage)
            print("PROBE still-coverage \(id) \(runtime) covered \(mask.count) drawn \(ratios.drawn) "
                  + "stray \(ratios.stray)")
            #expect(mask.count > 0, "\(id): the CPU projection covers no pixel")
            #expect(ratios.drawn >= Self.leastDrawn, "\(id): drawn \(ratios.drawn) of the covered pixels")
            #expect(ratios.stray <= Self.mostStray, "\(id): stray \(ratios.stray) of the empty pixels")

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
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-001", in: curriculum)
        let snapshot: SpireSceneSnapshot = try Self.scene(entry)
        let parts: Int = snapshot.parts.count
        let drawing: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: snapshot)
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
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        guard let found = try Self.stackedPlinth(in: curriculum) else {
            Issue.record("no still level has a plinth with a disc in its target stack")
            return
        }
        let entry: SpireCurriculumEntry = found.0
        let lifted: Int = found.1
        let level: ColorAlchemySpiresLevel = entry.level
        var stacks: SpireStacks = entry.target
        stacks.cells[lifted].removeLast()
        let before: SpireSceneSnapshot = try Self.scene(entry)
        let after: SpireSceneSnapshot = try Self.scene(entry, stacks: stacks)
        let changed: [SpirePartKey]? = Self.changedParts(before, after)
        guard let changed else {
            Issue.record("a lift changed the part list")
            return
        }
        let expected: [SpirePartKey] = [SpirePartKey(kind: .plinth, index: lifted), SpirePartKey(kind: .tray, index: 0)]
        #expect(changed == expected, "\(level.id): only plinth \(lifted) and the tray change")
        let rebuiltKeys: Set<SpirePartKey> = Set(expected)

        let drawing: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: before)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count)
        var kept: [(SpireScenePart, MeshRenderer)] = []
        var old: [SpirePartKey: MeshRenderer] = [:]
        for part in before.parts {
            let key: SpirePartKey = SpirePartKey(kind: part.kind, index: part.index)
            guard let renderer = drawing.renderer(part.kind, part.index) else {
                Issue.record("no renderer for \(part.kind.rawValue) \(part.index)")
                continue
            }
            if rebuiltKeys.contains(key) {
                old[key] = renderer
            } else {
                kept.append((part, renderer))
            }
        }
        #expect(kept.count == before.parts.count - expected.count, "every other part has a renderer")

        drawing.update(after)
        let updated: StillImage = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + expected.count,
                "only plinth \(lifted) and the tray are rebuilt")
        #expect(drawing.gpuParts == after.parts.count)
        for (part, renderer) in kept {
            let now: MeshRenderer? = drawing.renderer(part.kind, part.index)
            #expect(now === renderer, "the \(part.kind.rawValue) \(part.index) renderer is kept")
        }
        for key in expected {
            let now: MeshRenderer? = drawing.renderer(key.kind, key.index)
            #expect(now != nil && now !== old[key], "the \(key.kind.rawValue) \(key.index) part has a new renderer")
        }
        drawing.update(after)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + expected.count, "an equal snapshot rebuilds nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try Self.still(host)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.failureReason == nil)
        Self.finish(host)
    }

    @Test func failureDrawsNothingPartial() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try Self.entry("cas-021", in: curriculum)
        let snapshot: SpireSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: ColorAlchemySpiresGeometryDrawing = ColorAlchemySpiresGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, ColorAlchemySpiresGeometryDrawing)] = [("setup", setupFailure),
                                                                    ("build", buildFailure)]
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
