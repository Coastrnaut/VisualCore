// AuroraGeodeStillTests — feature R03-G23-04 T-R03G2304-022 (agent C) (SC-R03G2304-006; FR-R03G2304-011; US4 2,
// US5 1, 2; E11; research D8; spec §GL-still acceptance; contracts/scene.md §6, §7). Real GL stills of the compiled
// scene, drawn off screen through `RenderHost.renderOffscreen` with `AuroraGeodeGeometryDrawing`, in the shape of
// `PhaseGardenStillTests` of R03-G21-04:
//   - stillsMatchTheCPUCoverage: ag-001, ag-021, ag-041, ag-061 and ag-081 at their targets, tier 0, at 256 × 256, with
//     one renderer per part (9, 14, 16, 20 and 18). The CPU reference is the shared `ProjectedCoverage.mask` of every
//     part mesh under `projection(aspect: 1) · view()` of `AuroraGeodeSceneCompiler.camera`; its `ratios(lit:)` must
//     give drawn ≥ 0.95 (covered pixels with a lit pixel within 1 px) and stray ≤ 0.02 (lit pixels outside the mask
//     dilated by 1 px). Each still prints `PROBE still <id> <runtime> sha256=<hex>` (the SHA-256 of its PNG bytes) and
//     `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`. A PNG is written, as <id>.png, only when
//     `VC_WRITE_STILLS` names a folder (exported to the test runner as `TEST_RUNNER_VC_WRITE_STILLS`, never in an
//     argv). Compiling and drawing leave the level's play fingerprint unchanged.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part from the CPU snapshot and its pixels equal the first frame's.
//   - failureDrawsNothingPartial: a forced setup failure and a forced renderer build failure (after 2 builds) set
//     `failureReason`, leave 0 part renderers and draw only the clear colour; the host keeps presenting and the play
//     fingerprint is unchanged.
// The coverage compares outlines only (most of a picture is the bed), so the renderer count carries the parts in front
// of it. A pixel is lit when a channel is above 8 (`StillProbe.isLit`). Shared pieces, none copied: the pixel test, the
// PNG writer, the probe line and the leak count are `StillProbe`'s and `RenderHost.destroyCountingLeaks()` of
// VisualCoreRendering, the write switch is `RegressionFixtures.stillsFolder` of VisualCoreTestSupport.
// Serialized on the main actor (one GL context at a time); no wall-clock assertion. Simulator frames are never device
// evidence.
#if os(iOS)
import AuroraGeodeCore
import AuroraGeodeScene
import Foundation
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import AuroraGeodeExperience

/// The GL stills, the release and rebuild and the fail-closed drawing of `AuroraGeodeGeometryDrawing`.
///
/// Range: the five still levels at tier 0. Cost: eleven 256 × 256 frames in all. Deterministic on one runtime.
@Suite(.serialized) @MainActor struct AuroraGeodeStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The stills, the first level of each band: id and part count at the target (research D8).
    static let stills: [(id: String, parts: Int)] = [
        (id: "ag-001", parts: 9), (id: "ag-021", parts: 14), (id: "ag-041", parts: 16), (id: "ag-061", parts: 20),
        (id: "ag-081", parts: 18),
    ]
    /// The least fraction of covered pixels that must have a lit pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be lit.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`; a missing one fails the test. Cost: O(entries). Deterministic.
    static func entry(_ id: String, in curriculum: AuroraGeodeCurriculum) throws -> AuroraGeodeCurriculumEntry {
        let found: AuroraGeodeCurriculumEntry? = curriculum.entries.first { $0.level.id == id }
        return try #require(found, "no curriculum entry \(id)")
    }

    /// The scene of `entry`'s level at its target, tier 0. Cost: one compile. Deterministic.
    static func scene(_ entry: AuroraGeodeCurriculumEntry) throws -> AuroraGeodeSceneSnapshot {
        try AuroraGeodeSceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
    }

    /// One 256 × 256 offscreen frame of the host's scene. Cost: one frame and one read back. Deterministic.
    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// The CPU coverage of `snapshot` at 256 × 256 under the scene's camera at aspect 1 (rows top down). Cost:
    /// O(triangles + covered pixels). Deterministic.
    static func coverage(_ snapshot: AuroraGeodeSceneSnapshot) -> ProjectedCoverage {
        let camera: OrbitCamera = AuroraGeodeSceneCompiler.camera(snapshot, aspect: 1)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let meshes: [Mesh] = snapshot.parts.map { (part: AuroraGeodeScenePart) -> Mesh in part.mesh }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    // MARK: - Tests

    /// The five stills cover what the CPU projection covers, and drawing leaves the play state unchanged.
    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: AuroraGeodeCurriculum = try AuroraGeodeCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        for expected in Self.stills {
            let id: String = expected.id
            let entry: AuroraGeodeCurriculumEntry = try Self.entry(id, in: curriculum)
            let play: AuroraGeodePlay = AuroraGeodePlay(level: entry.level)
            let fingerprint: String = play.fingerprint
            let snapshot: AuroraGeodeSceneSnapshot = try Self.scene(entry)
            #expect(snapshot.tier == 0 && snapshot.detailTier == 0 && snapshot.setting == entry.target, "\(id)")
            #expect(snapshot.verdict == "solved", "\(id): \(snapshot.verdict)")
            #expect(snapshot.parts.count == expected.parts, "\(id): \(snapshot.parts.count) parts")

            let drawing: AuroraGeodeGeometryDrawing = AuroraGeodeGeometryDrawing(snapshot: snapshot)
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason == nil, "\(id): \(drawing.failureReason ?? "")")
            #expect(drawing.gpuParts == expected.parts, "\(id): \(drawing.gpuParts) renderers")
            #expect(host.destroyCountingLeaks() == 0, "\(id): leaked GPU objects")
            #expect(play.fingerprint == fingerprint, "\(id): compiling and drawing change no play state")
            #expect(AuroraGeodePlay(level: entry.level).fingerprint == fingerprint,
                    "\(id): a fresh play is unchanged")

            let pixels: Int = Self.size * Self.size
            try #require(image.width == Self.size && image.height == Self.size, "\(id): the still's size")
            let mask: ProjectedCoverage = Self.coverage(snapshot)
            var lit: [Bool] = [Bool](repeating: false, count: pixels)
            for p in 0..<pixels { lit[p] = StillProbe.isLit(image.rgba, offset: p * 4) }
            let ratios: (drawn: Double, stray: Double) = mask.ratios(lit: lit)
            print("PROBE still-coverage \(id) \(runtime) covered \(mask.count) drawn \(ratios.drawn) "
                  + "stray \(ratios.stray)")
            #expect(mask.count > 0, "\(id): the CPU projection covers no pixel")
            #expect(ratios.drawn >= Self.leastDrawn, "\(id): drawn \(ratios.drawn) of the covered pixels")
            #expect(ratios.stray <= Self.mostStray, "\(id): stray \(ratios.stray) of the empty pixels")

            let hex: String = try StillProbe.record(image, id: id, folder: folder)
            print(StillProbe.line(probe: "still", id: "\(id) \(runtime)", sha256: hex))
        }
    }

    /// A release, a memory warning and a new context each free every renderer; the next frame has equal pixels.
    @Test func releaseAndRebuild() throws {
        let curriculum: AuroraGeodeCurriculum = try AuroraGeodeCurriculum.load()
        let snapshot: AuroraGeodeSceneSnapshot = try Self.scene(try Self.entry("ag-001", in: curriculum))
        let parts: Int = snapshot.parts.count
        let drawing: AuroraGeodeGeometryDrawing = AuroraGeodeGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        #expect(drawing.gpuParts == 0, "nothing is built before the first frame")
        let first: StillImage = try Self.still(host)
        #expect(StillProbe.litPixels(first) > 0, "the first frame shows the scene")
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
        #expect(drawing.partBuilds == parts * 4, "every part is built once per rebuild")
        #expect(drawing.failureReason == nil)
        #expect(host.destroyCountingLeaks() == 0, "leaked GPU objects")
    }

    /// A forced setup failure and a forced build failure report their reason, hold nothing, draw only black and leave
    /// the play state unchanged.
    @Test func failureDrawsNothingPartial() throws {
        let curriculum: AuroraGeodeCurriculum = try AuroraGeodeCurriculum.load()
        let entry: AuroraGeodeCurriculumEntry = try Self.entry("ag-021", in: curriculum)
        let play: AuroraGeodePlay = AuroraGeodePlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let snapshot: AuroraGeodeSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: AuroraGeodeGeometryDrawing = AuroraGeodeGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: AuroraGeodeGeometryDrawing = AuroraGeodeGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(name: String, drawing: AuroraGeodeGeometryDrawing, builds: Int)] = [
            (name: "setup", drawing: setupFailure, builds: 0), (name: "build", drawing: buildFailure, builds: 2),
        ]
        for (name, drawing, builds) in cases {
            let host: RenderHost = try RenderHost(scene: drawing)
            let image: StillImage = try Self.still(host)
            #expect(drawing.failureReason != nil, "\(name): the reason is reported")
            #expect(drawing.partBuilds == builds, "\(name): \(drawing.partBuilds) builds before the failure")
            #expect(drawing.gpuParts == 0, "\(name): nothing is held")
            #expect(host.lastError == nil, "\(name): the host keeps presenting")
            #expect(StillProbe.litPixels(image) == 0, "\(name): only the clear colour is drawn")
            #expect(host.destroyCountingLeaks() == 0, "\(name): leaked GPU objects")
            #expect(play.fingerprint == fingerprint, "\(name): a failed drawing changes no play state")
        }
    }
}
#endif
