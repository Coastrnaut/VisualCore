// MoireObservatoryStillTests — feature R03-G22-04 T-R03G2204-027 (SC-R03G2204-006, FR-R03G2204-012; US4 2, US5 1 … 3;
// E10, E13; spec §GL-still acceptance; contract specs/r03-g22-04-procedural-geometry-scene-compiler/contracts/scene.md
// §7, §8). Real GL stills of the compiled scene, drawn off screen through `RenderHost.renderOffscreen` with
// `MoireObservatoryGeometryDrawing`, in the shape of `PhaseGardenStillTests` of R03-G21-04:
//   - stillsMatchTheCPUCoverage: mo-001, mo-021, mo-041, mo-061 and mo-081 (the first level of each band) at their
//     targets, tier 0, 256 × 256, black clear colour, with 10, 12, 12, 13 and 14 parts. The CPU reference is the shared
//     `ProjectedCoverage.mask` of every part mesh under `projection(aspect: 1) · view()` of the scene's camera; its
//     `ratios(lit:)` must give drawn ≥ 0.95 (covered pixels with a lit pixel within 1 px) and stray ≤ 0.02 (lit pixels
//     outside the mask dilated by 1 px). It proves the outline only, because the board lies behind the gratings. Each
//     still prints `PROBE still <id> <runtime> sha256=<hex>` (the SHA-256 of its PNG bytes) and
//     `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`. A PNG is written, as <id>.png, only when
//     `VC_WRITE_STILLS` names a folder (exported to the test runner as `TEST_RUNNER_VC_WRITE_STILLS`, never in an
//     argv). Compiling and drawing leave the level's play fingerprint unchanged.
//   - everyKindReachesThePixels: each still again without one kind, from a copy of the snapshot with the same bounds,
//     so with the same camera. A pixel differs when any channel does; at least 100 pixels differ for `grating`, at
//     least 10 for `frame`, `marks`, `field`, `dial`, `stars` and `verdict`. `board` is the outline and only mo-061
//     has a `tally`, so neither is tried. It prints 35 lines `PROBE still-without <id> <kind> pixels=<n>`.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part from the CPU snapshot and its pixels equal the first frame's.
//   - failureDrawsNothingPartial: a forced setup failure and a forced renderer build failure (after 2 builds) set
//     `failureReason`, leave 0 part renderers and draw only the clear colour; the host keeps presenting and the play
//     fingerprint is unchanged.
// A pixel is lit when a channel is above 8 (`StillProbe.isLit`). Shared pieces, none copied: the pixel test, the PNG
// writer, the probe line and the leak count are `StillProbe`'s and `RenderHost.destroyCountingLeaks()` of
// VisualCoreRendering, the write switch is `RegressionFixtures.stillsFolder` of VisualCoreTestSupport.
// Serialized on the main actor (one GL context at a time); no wall-clock assertion. Simulator frames are never device
// evidence.
#if os(iOS)
import Foundation
import MoireObservatoryCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import MoireObservatoryExperience
@testable import MoireObservatoryScene

/// The GL stills, the frames without one kind, the release and rebuild and the fail-closed drawing of
/// `MoireObservatoryGeometryDrawing`.
///
/// Range: the five still levels at tier 0. Cost: 51 frames of 256 × 256 in all. Deterministic on one runtime.
@Suite(.serialized) @MainActor struct MoireObservatoryStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The stills, the first level of each band: id, target setting and part count (tasks.md §Fixtures).
    static let stills: [(id: String, target: String, parts: Int)] = [
        (id: "mo-001", target: "4/1,0/0", parts: 10), (id: "mo-021", target: "0/0,0/0,4/2", parts: 12),
        (id: "mo-041", target: "0/1,3/3,0/2", parts: 12), (id: "mo-061", target: "0/0,0/0,2/2", parts: 13),
        (id: "mo-081", target: "6/1,4/2,4/2,7/3", parts: 14),
    ]
    /// The kinds that are left out one at a time, with the least number of pixels that must differ (contract §8).
    static let leastPixels: [(kind: MoirePartKind, pixels: Int)] = [
        (kind: .frame, pixels: 10), (kind: .marks, pixels: 10), (kind: .field, pixels: 10),
        (kind: .grating, pixels: 100), (kind: .dial, pixels: 10), (kind: .stars, pixels: 10),
        (kind: .verdict, pixels: 10),
    ]
    /// The least fraction of covered pixels that must have a lit pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be lit.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`; a missing one fails the test. Cost: O(entries). Deterministic.
    static func entry(_ id: String, in curriculum: MoireObservatoryCurriculum) throws
        -> MoireObservatoryCurriculumEntry {
        let found: MoireObservatoryCurriculumEntry? = curriculum.entries.first { $0.level.id == id }
        return try #require(found, "no curriculum entry \(id)")
    }

    /// The scene of `entry`'s level at its target, tier 0. Cost: one compile. Deterministic.
    static func scene(_ entry: MoireObservatoryCurriculumEntry) throws -> MoireSceneSnapshot {
        try MoireObservatorySceneCompiler.compile(entry.level, setting: entry.target, tier: 0)
    }

    /// One 256 × 256 offscreen frame of the host's scene. Cost: one frame and one read back. Deterministic.
    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// The still of `snapshot` from a drawing and a context of its own, which are freed again; `name` heads a failure.
    /// Every part must have a renderer and nothing may leak. Cost: one build per part and one frame. Deterministic.
    static func frame(_ snapshot: MoireSceneSnapshot, _ name: String) throws -> StillImage {
        let drawing: MoireObservatoryGeometryDrawing = MoireObservatoryGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try still(host)
        #expect(drawing.failureReason == nil, "\(name): \(drawing.failureReason ?? "")")
        #expect(drawing.gpuParts == snapshot.parts.count, "\(name): \(drawing.gpuParts) renderers")
        #expect(host.destroyCountingLeaks() == 0, "\(name): leaked GPU objects")
        try #require(image.width == size && image.height == size, "\(name): the still's size")
        return image
    }

    /// The CPU coverage of `snapshot` at 256 × 256 under the scene's camera at aspect 1 (rows top down). Cost:
    /// O(triangles + covered pixels). Deterministic.
    static func coverage(_ snapshot: MoireSceneSnapshot) -> ProjectedCoverage {
        let camera: OrbitCamera = MoireObservatorySceneCompiler.camera(snapshot)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let meshes: [Mesh] = snapshot.parts.map { (part: MoireScenePart) -> Mesh in part.mesh }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    /// `snapshot` without the parts of `kind`, everything else unchanged: the bounds stay, so the camera does. The
    /// counts are those of the remaining parts. Range: any kind. Cost: O(parts). Deterministic.
    static func without(_ kind: MoirePartKind, _ snapshot: MoireSceneSnapshot) -> MoireSceneSnapshot {
        var parts: [MoireScenePart] = []
        var vertices: Int = 0
        for part in snapshot.parts where part.kind != kind {
            parts.append(part)
            vertices += part.mesh.positions.count
        }
        return MoireSceneSnapshot(fingerprint: snapshot.fingerprint, setting: snapshot.setting, tier: snapshot.tier,
                                  detailTier: snapshot.detailTier, parts: parts, gratings: snapshot.gratings,
                                  dials: snapshot.dials, verdict: snapshot.verdict, readout: snapshot.readout,
                                  judgement: snapshot.judgement, vertexCount: vertices, drawCalls: parts.count,
                                  boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    /// The number of pixels of two images of one size of which any channel differs. Cost: O(pixels). Deterministic.
    static func differingPixels(_ a: StillImage, _ b: StillImage) -> Int {
        var count: Int = 0
        for offset in stride(from: 0, to: min(a.rgba.count, b.rgba.count), by: 4) {
            for channel in offset..<(offset + 4) where a.rgba[channel] != b.rgba[channel] {
                count += 1
                break
            }
        }
        return count
    }

    // MARK: - Tests

    /// The five stills cover what the CPU projection covers, and drawing leaves the play state unchanged.
    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: MoireObservatoryCurriculum = try MoireObservatoryCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        for expected in Self.stills {
            let id: String = expected.id
            let entry: MoireObservatoryCurriculumEntry = try Self.entry(id, in: curriculum)
            let play: MoireObservatoryPlay = MoireObservatoryPlay(level: entry.level)
            let fingerprint: String = play.fingerprint
            let snapshot: MoireSceneSnapshot = try Self.scene(entry)
            #expect(entry.target.line == expected.target, "\(id): target \(entry.target.line)")
            #expect(snapshot.tier == 0 && snapshot.detailTier == 0 && snapshot.setting == entry.target, "\(id)")
            #expect(snapshot.parts.count == expected.parts, "\(id): \(snapshot.parts.count) parts")

            let image: StillImage = try Self.frame(snapshot, id)
            #expect(play.fingerprint == fingerprint, "\(id): compiling and drawing change no play state")
            #expect(MoireObservatoryPlay(level: entry.level).fingerprint == fingerprint,
                    "\(id): a fresh play is unchanged")

            let pixels: Int = Self.size * Self.size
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

    /// Every still changes when the parts of one kind are left out, so each of the seven kinds is really drawn.
    @Test func everyKindReachesThePixels() throws {
        let curriculum: MoireObservatoryCurriculum = try MoireObservatoryCurriculum.load()
        for expected in Self.stills {
            let id: String = expected.id
            let snapshot: MoireSceneSnapshot = try Self.scene(try Self.entry(id, in: curriculum))
            let whole: StillImage = try Self.frame(snapshot, id)
            for (kind, least) in Self.leastPixels {
                let name: String = "\(id) without \(kind.rawValue)"
                let rest: MoireSceneSnapshot = Self.without(kind, snapshot)
                #expect(rest.parts.count < snapshot.parts.count, "\(name): the still has such a part")
                #expect(rest.boundsCentre == snapshot.boundsCentre && rest.boundsRadius == snapshot.boundsRadius,
                        "\(name): the same camera")
                let image: StillImage = try Self.frame(rest, name)
                let pixels: Int = Self.differingPixels(whole, image)
                print("PROBE still-without \(id) \(kind.rawValue) pixels=\(pixels)")
                #expect(pixels >= least, "\(name): \(pixels) pixels differ, at least \(least) expected")
            }
        }
    }

    /// A release, a memory warning and a new context each free every renderer; the next frame has equal pixels.
    @Test func releaseAndRebuild() throws {
        let curriculum: MoireObservatoryCurriculum = try MoireObservatoryCurriculum.load()
        let snapshot: MoireSceneSnapshot = try Self.scene(try Self.entry("mo-001", in: curriculum))
        let parts: Int = snapshot.parts.count
        let drawing: MoireObservatoryGeometryDrawing = MoireObservatoryGeometryDrawing(snapshot: snapshot)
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

    /// A forced setup failure and a forced build failure report their reason, hold nothing and draw only black.
    @Test func failureDrawsNothingPartial() throws {
        let curriculum: MoireObservatoryCurriculum = try MoireObservatoryCurriculum.load()
        let entry: MoireObservatoryCurriculumEntry = try Self.entry("mo-021", in: curriculum)
        let play: MoireObservatoryPlay = MoireObservatoryPlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let snapshot: MoireSceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: MoireObservatoryGeometryDrawing = MoireObservatoryGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: MoireObservatoryGeometryDrawing = MoireObservatoryGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(name: String, drawing: MoireObservatoryGeometryDrawing, builds: Int)] = [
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
            #expect(play.fingerprint == fingerprint, "\(name): a failure changes no play state")
        }
        #expect(MoireObservatoryPlay(level: entry.level).fingerprint == fingerprint, "a fresh play is unchanged")
    }
}
#endif
