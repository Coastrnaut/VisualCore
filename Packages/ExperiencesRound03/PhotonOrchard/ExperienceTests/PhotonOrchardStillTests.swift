// PhotonOrchardStillTests — feature R03-G17-04 T-R03G1704-026 (agent D) (SC-R03G1704-006; FR-R03G1704-011; research
// D8 (colour roles, still levels); contracts/scene.md §4; checklist CHK039, CHK044 … CHK046). Real GL stills of the
// compiled scene, drawn off screen through `RenderHost.renderOffscreen` with `PhotonOrchardGeometryDrawing`, in the
// shape of `ColorVaultsStillTests` at R03-G16-04:
//   - stillsMatchTheCPUCoverage: po-001, po-021, po-041, po-061 and po-081 at their target settings (entry `target`),
//     tier 0, at 256 × 256. The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under
//     `projection(aspect: 1) · view()` of `PhotonOrchardSceneCompiler.camera`; its `ratios(lit:)` must give drawn ≥
//     0.95 (covered pixels with a non-black pixel, a channel above 8, within 1 px) and stray ≤ 0.02 (non-black pixels
//     outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime> sha256=<hex>` (the SHA-256 of
//     its PNG bytes) and `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`, and, when
//     `VC_WRITE_STILLS` names a folder (the absolute path of docs/apps/photon-orchard/stills/ios27, then ios26,
//     exported to the test runner as `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>.png. Compiling and
//     drawing leave the level's play fingerprint unchanged.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part from the CPU snapshot and its pixels equal the first frame's.
//   - failureDrawsNothingPartial: a forced setup failure, and a renderer build failing after two parts, each set
//     `failureReason`, hold 0 renderers and draw only black.
// Every host is destroyed with no leaked GPU object. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import PhotonOrchardScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import PhotonOrchardExperience

/// A still level missing from the curriculum.
struct MissingPhotonLevel: Error, Sendable {
    /// The level id that was not found.
    let id: String
}

/// The GL stills, the release and rebuild and the fail-closed drawing of `PhotonOrchardGeometryDrawing`.
@Suite(.serialized) @MainActor struct PhotonOrchardStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The levels drawn as stills, the first of each band (research D8).
    static let stillIDs: [String] = ["po-001", "po-021", "po-041", "po-061", "po-081"]
    /// A channel above this value is non-black.
    static let blackThreshold: UInt8 = 8
    /// The least fraction of covered pixels that must have a non-black pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be non-black.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`.
    static func entry(_ id: String, in curriculum: PhotonOrchardCurriculum) throws -> PhotonCurriculumEntry {
        for candidate in curriculum.entries where candidate.level.id == id {
            return candidate
        }
        Issue.record("no curriculum entry \(id)")
        throw MissingPhotonLevel(id: id)
    }

    /// The scene of `entry`'s level at its target setting, tier 0.
    static func scene(_ entry: PhotonCurriculumEntry) throws -> PhotonSceneSnapshot {
        try PhotonOrchardSceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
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
    static func coverage(_ snapshot: PhotonSceneSnapshot, size: Int) -> ProjectedCoverage {
        let camera: OrbitCamera = PhotonOrchardSceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        var meshes: [Mesh] = []
        meshes.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts { meshes.append(part.mesh) }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    // MARK: - Tests

    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = ProcessInfo.processInfo.environment["VC_WRITE_STILLS"]
        let size: Int = Self.size
        for id in Self.stillIDs {
            let entry: PhotonCurriculumEntry = try Self.entry(id, in: curriculum)
            let play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
            let fingerprint: String = play.fingerprint
            let snapshot: PhotonSceneSnapshot = try Self.scene(entry)
            #expect(snapshot.tier == 0 && snapshot.setting == entry.target, "\(id)")
            let drawing: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason == nil, "\(id): \(drawing.failureReason ?? "")")
            #expect(drawing.gpuParts == snapshot.parts.count, "\(id)")
            Self.finish(host)
            #expect(image.width == size && image.height == size, "\(id)")
            #expect(play.fingerprint == fingerprint, "\(id): compiling and drawing change no play state")
            #expect(PhotonOrchardPlay(level: entry.level).fingerprint == fingerprint,
                    "\(id): a fresh play is unchanged")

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
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry("po-001", in: curriculum)
        let snapshot: PhotonSceneSnapshot = try Self.scene(entry)
        let parts: Int = snapshot.parts.count
        let drawing: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: snapshot)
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

    @Test func failureDrawsNothingPartial() throws {
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Self.entry("po-021", in: curriculum)
        let snapshot: PhotonSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: PhotonOrchardGeometryDrawing = PhotonOrchardGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(String, PhotonOrchardGeometryDrawing)] = [("setup", setupFailure), ("build", buildFailure)]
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
