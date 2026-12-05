// PrismSymphonyStillTests — feature R03-G03-04 T-R03G0304-015 (agent E) (FR-R03G0304-011, FR-R03G0304-012;
// SC-R03G0304-006; US5; spec clarification 4; research D6, D8; contracts/scene.md). Real GL stills of the compiled
// scene, drawn off screen through `RenderHost.renderOffscreen` with `PrismSymphonyGeometryDrawing`:
//   - stillsMatchTheCPUCoverage: ps-001, ps-021, ps-041, ps-061 and ps-081 at their curriculum target, tier 0, at
//     256 × 256. The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under
//     `projection(aspect: 1) · view()` of `PrismSymphonySceneCompiler.camera`; its `ratios(lit:)` must give
//     drawn ≥ 0.95 (covered pixels with a non-black pixel, a channel above 8, within 1 px) and stray ≤ 0.02
//     (non-black pixels outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime>
//     sha256=<hex>` (the SHA-256 of its PNG bytes) and, when `VC_WRITE_STILLS` names a folder, is written there as
//     <id>.png.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part and its pixels equal the first frame's.
//   - updateRebuildsOnlyChangedParts: one adjustable prism's setting index changes only that prism's part; every
//     other renderer is the same object after the update, only that part is rebuilt, and the frame equals a full
//     rebuild's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-008 (agent K) (research D9, lift M8): the stills folder is the shared
// `RegressionFixtures.stillsFolder` (VC_WRITE_STILLS, nil when unset or empty, as the write guard skipped it);
// every PROBE line and written still is unchanged.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

@Suite(.serialized) @MainActor struct PrismSymphonyStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["ps-001", "ps-021", "ps-041", "ps-061", "ps-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must have a non-black pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be non-black.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: PrismCurriculum) throws -> PrismCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw PrismSymphonySceneError.settings("missing level \(id)")
    }

    /// The scene of `entry` at `settings` (its target when nil), tier 0.
    static func scene(_ entry: PrismCurriculumEntry, settings: PrismSettings? = nil) throws -> PrismSceneSnapshot {
        try PrismSymphonySceneCompiler.compile(entry.level, settings: settings ?? entry.target, tier: 0)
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
    static func coverage(_ snapshot: PrismSceneSnapshot, size: Int) -> ProjectedCoverage {
        let camera: OrbitCamera = PrismSymphonySceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var meshes: [Mesh] = []
        meshes.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts { meshes.append(part.mesh) }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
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

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: PrismCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: PrismSceneSnapshot = try Self.scene(entry)
            let drawing: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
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
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-001", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        let parts: Int = snapshot.parts.count
        let drawing: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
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
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-041", in: curriculum)
        guard let turned = entry.level.adjustablePrisms.first else {
            Issue.record("ps-041 has no adjustable prism")
            return
        }
        let allowed: Int = entry.level.prisms[turned].allowed.count
        var indices: [Int] = entry.target.indices
        indices[turned] = (indices[turned] + 1) % allowed
        let before: PrismSceneSnapshot = try Self.scene(entry)
        let after: PrismSceneSnapshot = try Self.scene(entry, settings: PrismSettings(indices: indices))
        let changed: [PrismPartKey]? = Self.changedParts(before, after)
        guard let changed else {
            Issue.record("a setting change changed the part list")
            return
        }
        let expected: [PrismPartKey] = [PrismPartKey(kind: .prism, index: turned)]
        #expect(changed == expected, "only prism \(turned) changes")

        let drawing: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: before)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count)
        var kept: [(PrismScenePart, MeshRenderer)] = []
        for part in before.parts where !(part.kind == .prism && part.index == turned) {
            guard let renderer = drawing.renderer(part.kind, part.index) else {
                Issue.record("no renderer for \(part.kind.rawValue) \(part.index)")
                continue
            }
            kept.append((part, renderer))
        }
        #expect(kept.count == before.parts.count - 1, "every other part has a renderer")
        let old: MeshRenderer? = drawing.renderer(.prism, turned)

        drawing.update(after)
        let updated: StillImage = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + 1, "only the turned prism is rebuilt")
        #expect(drawing.gpuParts == after.parts.count)
        for (part, renderer) in kept {
            let now: MeshRenderer? = drawing.renderer(part.kind, part.index)
            #expect(now === renderer, "the \(part.kind.rawValue) \(part.index) renderer is kept")
        }
        let rebuiltPrism: MeshRenderer? = drawing.renderer(.prism, turned)
        #expect(rebuiltPrism != nil && rebuiltPrism !== old, "the turned prism has a new renderer")
        drawing.update(after)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count + 1, "an equal snapshot rebuilds nothing")

        drawing.releaseGPU()
        let rebuilt: StillImage = try Self.still(host)
        #expect(updated == rebuilt, "the partly rebuilt frame equals a full rebuild")
        #expect(drawing.failureReason == nil)
        Self.finish(host)
    }

    @Test func failureDrawsNothingPartial() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try Self.entry("ps-021", in: curriculum)
        let snapshot: PrismSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: PrismSymphonyGeometryDrawing = PrismSymphonyGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PrismSymphonyGeometryDrawing)] = [("setup", setupFailure), ("build", buildFailure)]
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
