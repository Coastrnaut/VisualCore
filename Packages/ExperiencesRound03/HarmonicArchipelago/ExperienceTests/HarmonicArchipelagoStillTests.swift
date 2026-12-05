// HarmonicArchipelagoStillTests — feature R03-G04-04 T-R03G0404-015 (agent D) (FR-R03G0404-011;
// SC-R03G0404-006; spec clarification §Colour roles; research D6; contracts/scene.md). Real GL stills of the compiled
// scene, drawn off screen through `RenderHost.renderOffscreen` with `HarmonicArchipelagoGeometryDrawing`:
//   - stillsMatchTheCPUCoverage: ha-001, ha-021, ha-041, ha-061 and ha-081 at their curriculum target, tick 0, tier 0,
//     at 256 × 256. The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under
//     `projection(aspect: 1) · view()` of `HarmonicArchipelagoSceneCompiler.camera`; its `ratios(lit:)` must give
//     drawn ≥ 0.95 (covered pixels with a non-black pixel, a channel above 8, within 1 px) and stray ≤ 0.02
//     (non-black pixels outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime>
//     sha256=<hex>` (the SHA-256 of its PNG bytes) and, when `VC_WRITE_STILLS` names a folder, is written there as
//     <id>.png.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part and its pixels equal the first frame's.
//   - updateRebuildsOnlyChangedParts: one island's step (an island with more than one step) changes only that
//     island's part (its crown) and the membranes of the bridges touching it; every other renderer is the same object
//     after the update, only those parts are rebuilt, and the frame equals a full rebuild's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M8: the `VC_WRITE_STILLS` folder is read through
// `RegressionFixtures.stillsFolder` (VisualCoreTestSupport; an empty value now names no folder). Every probe line
// and still name is unchanged.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience

@Suite(.serialized) @MainActor struct HarmonicArchipelagoStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["ha-001", "ha-021", "ha-041", "ha-061", "ha-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must have a non-black pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be non-black.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: ArchipelagoCurriculum) throws -> ArchipelagoCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw HarmonicArchipelagoSceneError.settings("missing level \(id)")
    }

    /// The scene of `entry` at `settings` (its target when nil), tick 0, tier 0.
    static func scene(_ entry: ArchipelagoCurriculumEntry,
                      settings: ArchipelagoSettings? = nil) throws -> ArchipelagoSceneSnapshot {
        try HarmonicArchipelagoSceneCompiler.compile(entry.level, settings: settings ?? entry.target, tick: 0, tier: 0)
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
    static func coverage(_ snapshot: ArchipelagoSceneSnapshot, size: Int) -> ProjectedCoverage {
        let camera: OrbitCamera = HarmonicArchipelagoSceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var meshes: [Mesh] = []
        meshes.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts { meshes.append(part.mesh) }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    /// The parts of two snapshots of one level whose meshes differ; nil if the part lists disagree.
    static func changedParts(_ before: ArchipelagoSceneSnapshot,
                             _ after: ArchipelagoSceneSnapshot) -> [ArchipelagoPartKey]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [ArchipelagoPartKey] = []
        for i in 0..<before.parts.count {
            let old: ArchipelagoScenePart = before.parts[i]
            let new: ArchipelagoScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(ArchipelagoPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// The first still level with an island of more than one step that a bridge touches, and that island.
    static func steppedIsland(in curriculum: ArchipelagoCurriculum) throws -> (ArchipelagoCurriculumEntry, Int)? {
        let order: [String] = ["ha-041", "ha-021", "ha-061", "ha-081", "ha-001"]
        for id in order {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id, in: curriculum)
            for i in 0..<entry.level.islands.count where entry.level.islands[i].steps > 1 {
                for bridge in entry.level.bridges where bridge.from == i || bridge.to == i {
                    _ = bridge
                    return (entry, i)
                }
            }
        }
        return nil
    }

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: ArchipelagoCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: ArchipelagoSceneSnapshot = try Self.scene(entry)
            let drawing: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: snapshot)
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
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-001", in: curriculum)
        let snapshot: ArchipelagoSceneSnapshot = try Self.scene(entry)
        let parts: Int = snapshot.parts.count
        let drawing: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: snapshot)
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
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        guard let found = try Self.steppedIsland(in: curriculum) else {
            Issue.record("no still level has a bridged island with more than one step")
            return
        }
        let entry: ArchipelagoCurriculumEntry = found.0
        let turned: Int = found.1
        let level: HarmonicArchipelagoLevel = entry.level
        var settings: ArchipelagoSettings = entry.target
        settings.steps[turned] = (settings.steps[turned] + 1) % level.islands[turned].steps
        let before: ArchipelagoSceneSnapshot = try Self.scene(entry)
        let after: ArchipelagoSceneSnapshot = try Self.scene(entry, settings: settings)
        let changed: [ArchipelagoPartKey]? = Self.changedParts(before, after)
        guard let changed else {
            Issue.record("a step change changed the part list")
            return
        }
        var expected: [ArchipelagoPartKey] = [ArchipelagoPartKey(kind: .island, index: turned)]
        for b in 0..<level.bridges.count where level.bridges[b].from == turned || level.bridges[b].to == turned {
            expected.append(ArchipelagoPartKey(kind: .membrane, index: b))
        }
        #expect(changed == expected, "\(level.id): only island \(turned) and the membranes of its bridges change")
        let rebuiltKeys: Set<ArchipelagoPartKey> = Set(expected)

        let drawing: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: before)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count)
        var kept: [(ArchipelagoScenePart, MeshRenderer)] = []
        var old: [ArchipelagoPartKey: MeshRenderer] = [:]
        for part in before.parts {
            let key: ArchipelagoPartKey = ArchipelagoPartKey(kind: part.kind, index: part.index)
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
                "only island \(turned) and \(expected.count - 1) membranes are rebuilt")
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
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try Self.entry("ha-021", in: curriculum)
        let snapshot: ArchipelagoSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: HarmonicArchipelagoGeometryDrawing = HarmonicArchipelagoGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, HarmonicArchipelagoGeometryDrawing)] = [("setup", setupFailure),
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
