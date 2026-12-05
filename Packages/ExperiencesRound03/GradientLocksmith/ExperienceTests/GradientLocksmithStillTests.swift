// GradientLocksmithStillTests — feature R03-G06-04 T-R03G0604-017 (agent D) (FR-R03G0604-011;
// SC-R03G0604-006; spec clarification 5 (colour roles); research D11; contracts/scene.md). Real GL stills of the
// compiled scene, drawn off screen through `RenderHost.renderOffscreen` with `GradientLocksmithGeometryDrawing`:
//   - stillsMatchTheCPUCoverage: gl-001, gl-021, gl-041, gl-061 and gl-081 at their start offsets, tier 0, at
//     256 × 256. The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under
//     `projection(aspect: 1) · view()` of `GradientLocksmithSceneCompiler.camera`; its `ratios(lit:)` must give
//     drawn ≥ 0.95 (covered pixels with a non-black pixel, a channel above 8, within 1 px) and stray ≤ 0.02
//     (non-black pixels outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime>
//     sha256=<hex>` (the SHA-256 of its PNG bytes) and, when `VC_WRITE_STILLS` names a folder (by convention
//     docs/apps/gradient-locksmith/stills/<runtime>/), is written there as <id>.png.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part and its pixels equal the first frame's.
//   - updateRebuildsOnlyChangedParts: turning one free wheel by +1 (`GradientLocksmithPuzzle.apply`, preferring a
//     free wheel with a geared follower) changes only the wheel parts whose offset moved (the turned wheel and its
//     followers; belts, pins and hub are offset-free); every other renderer is the same object after the update, only
//     those parts are rebuilt, and the frame equals a full rebuild's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import GradientLocksmithScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import GradientLocksmithExperience

/// A still level missing from the curriculum.
struct MissingLockLevel: Error, Sendable {
    /// The level id that was not found.
    let id: String
}

@Suite(.serialized) @MainActor struct GradientLocksmithStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, one per band.
    static let stillIDs: [String] = ["gl-001", "gl-021", "gl-041", "gl-061", "gl-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must have a non-black pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be non-black.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: LockCurriculum) throws -> LockCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingLockLevel(id: id)
    }

    /// The scene of `level` at `offsets` (its start offsets when nil), tier 0.
    static func scene(_ level: GradientLocksmithLevel, offsets: LockOffsets? = nil) throws -> LockSceneSnapshot {
        try GradientLocksmithSceneCompiler.compile(level, offsets: offsets ?? level.startOffsets, tier: 0)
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
    static func coverage(_ snapshot: LockSceneSnapshot, size: Int) -> ProjectedCoverage {
        let camera: OrbitCamera = GradientLocksmithSceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var meshes: [Mesh] = []
        meshes.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts { meshes.append(part.mesh) }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    /// The parts of two snapshots of one level whose meshes differ; nil if the part lists disagree.
    static func changedParts(_ before: LockSceneSnapshot, _ after: LockSceneSnapshot) -> [LockPartKey]? {
        guard before.parts.count == after.parts.count else { return nil }
        var changed: [LockPartKey] = []
        for i in 0..<before.parts.count {
            let old: LockScenePart = before.parts[i]
            let new: LockScenePart = after.parts[i]
            guard old.kind == new.kind, old.index == new.index else { return nil }
            if old.mesh != new.mesh { changed.append(LockPartKey(kind: new.kind, index: new.index)) }
        }
        return changed
    }

    /// Whether some wheel of `level` is geared on wheel `wheel`.
    static func hasFollower(_ level: GradientLocksmithLevel, _ wheel: Int) -> Bool {
        for candidate in level.wheels where candidate.driver == wheel {
            return true
        }
        return false
    }

    /// The first still level and free wheel to turn by +1 from the start offsets, preferring a free wheel with a geared
    /// follower; nil if no still level has a legal turn.
    static func turn(in curriculum: LockCurriculum) throws -> (GradientLocksmithLevel, LockMove, LockOffsets)? {
        var fallback: (GradientLocksmithLevel, LockMove, LockOffsets)?
        for id in Self.stillIDs {
            let level: GradientLocksmithLevel = try Self.entry(id, in: curriculum).level
            let puzzle: GradientLocksmithPuzzle = GradientLocksmithPuzzle(level: level)
            for wheel in level.freeWheels {
                let move: LockMove = LockMove(wheel: wheel, direction: 1)
                guard let after = puzzle.apply(move, to: level.startOffsets) else { continue }
                if Self.hasFollower(level, wheel) { return (level, move, after) }
                if fallback == nil { fallback = (level, move, after) }
            }
        }
        return fallback
    }

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: LockCurriculumEntry = try Self.entry(id, in: curriculum)
            let snapshot: LockSceneSnapshot = try Self.scene(entry.level)
            let drawing: GradientLocksmithGeometryDrawing = GradientLocksmithGeometryDrawing(snapshot: snapshot)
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-001", in: curriculum)
        let snapshot: LockSceneSnapshot = try Self.scene(entry.level)
        let parts: Int = snapshot.parts.count
        let drawing: GradientLocksmithGeometryDrawing = GradientLocksmithGeometryDrawing(snapshot: snapshot)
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        guard let found = try Self.turn(in: curriculum) else {
            Issue.record("no still level has a legal turn of a free wheel")
            return
        }
        let level: GradientLocksmithLevel = found.0
        let move: LockMove = found.1
        let offsets: LockOffsets = found.2
        let start: LockOffsets = level.startOffsets
        var expected: [LockPartKey] = []
        for w in 0..<level.wheels.count where start.wheels[w] != offsets.wheels[w] {
            expected.append(LockPartKey(kind: .wheel, index: w))
        }
        #expect(expected.contains(LockPartKey(kind: .wheel, index: move.wheel)), "\(level.id): the turned wheel moves")
        let before: LockSceneSnapshot = try Self.scene(level)
        let after: LockSceneSnapshot = try Self.scene(level, offsets: offsets)
        let changed: [LockPartKey]? = Self.changedParts(before, after)
        guard let changed else {
            Issue.record("a turn changed the part list")
            return
        }
        #expect(changed == expected, "\(level.id): only the wheels moved by turning wheel \(move.wheel) change")
        let rebuiltKeys: Set<LockPartKey> = Set(expected)

        let drawing: GradientLocksmithGeometryDrawing = GradientLocksmithGeometryDrawing(snapshot: before)
        let host: RenderHost = try RenderHost(scene: drawing)
        _ = try Self.still(host)
        #expect(drawing.partBuilds == before.parts.count)
        var kept: [(LockScenePart, MeshRenderer)] = []
        var old: [LockPartKey: MeshRenderer] = [:]
        for part in before.parts {
            let key: LockPartKey = LockPartKey(kind: part.kind, index: part.index)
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
                "only the \(expected.count) moved wheel parts are rebuilt")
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
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try Self.entry("gl-021", in: curriculum)
        let snapshot: LockSceneSnapshot = try Self.scene(entry.level)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: GradientLocksmithGeometryDrawing = GradientLocksmithGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: GradientLocksmithGeometryDrawing = GradientLocksmithGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, GradientLocksmithGeometryDrawing)] = [("setup", setupFailure), ("build", buildFailure)]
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
