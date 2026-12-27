// SnowflakeFoundryStillTests — feature R03-G24-04 T-R03G2404-031 (agent C) (SC-R03G2404-006; FR-R03G2404-011; US4 2,
// US5 1, 2, 3; E9; plan R1; spec §GL-still acceptance; contracts/scene.md §6, §7). Real GL stills of the compiled
// scene, drawn off screen through `RenderHost.renderOffscreen` with `SnowflakeFoundryGeometryDrawing`, in the shape of
// the still tests of Aurora Geode (R03-G23-04) and Moire Observatory (R03-G22-04):
//   - stillsMatchTheCPUCoverage: sf-001, sf-021, sf-041, sf-061 and sf-081 (the first level of each band) at their
//     targets, last tick, tier 0, 256 × 256, black clear colour, with 16 renderers each. The CPU reference is the
//     shared `ProjectedCoverage.mask` of every part mesh under `projection(aspect: 1) · view()` of the scene's camera;
//     its `ratios(lit:)` must give drawn ≥ 0.95 (covered pixels with a lit pixel within 1 px) and stray ≤ 0.02 (lit
//     pixels outside the mask dilated by 1 px). Each still prints `PROBE still <id> <runtime> sha256=<hex>` (the
//     SHA-256 of its PNG bytes) and `PROBE still-coverage <id> <runtime> covered <n> drawn <r> stray <r>`. A PNG is
//     written, as <id>.png, only when `VC_WRITE_STILLS` names a folder (exported to the test runner as
//     `TEST_RUNNER_VC_WRITE_STILLS`, never in an argv). Compiling and drawing leave the play fingerprint unchanged.
//   - everyKindIsSeen: each still again without one kind (`hiddenKindForTesting`), so with the same snapshot and
//     camera. At least 100 pixels differ, 60 for `clock` and `arms`, 10 for `studs` and `seeds`. A pixel differs when
//     its R, G or B byte does. It prints 55 lines `PROBE still-without <id> <kind> pixels=<n>`.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     part renderers; the next frame rebuilds every part from the CPU snapshot and its pixels equal the first frame's.
//   - failureDrawsNothingPartial: a forced setup failure and a forced renderer build failure (after 2 builds) set
//     `failureReason`, leave 0 part renderers and draw only the clear colour; the host keeps presenting and the play
//     fingerprint is unchanged.
// The coverage compares outlines only: mould and console lie behind everything else, so a missing shape in front of
// them does not lower it. That is why the omission test stands beside it. The reverse holds too: a covered pixel counts
// as drawn only when a byte is above 8 (`StillProbe.isLit`), so a dark flat part can lower the coverage without a fault
// in its shape. Here the darkest role, the mould, keeps a blue byte of about 10 in full shade (0.28 at ambient 0.15).
// Neither number says that a picture is easy to read; the five PNGs are looked at in T-R03G2404-040.
// Shared pieces, none copied: the pixel test, the PNG writer, the probe line and the leak count are `StillProbe`'s and
// `RenderHost.destroyCountingLeaks()` of VisualCoreRendering, the write switch is `RegressionFixtures.stillsFolder` of
// VisualCoreTestSupport. Serialized on the main actor (one GL context at a time); no wall-clock assertion. Simulator
// frames are never device evidence.
#if os(iOS)
import Foundation
import SnowflakeFoundryCore
import SnowflakeFoundryScene
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import SnowflakeFoundryExperience

/// The GL stills, the frames without one kind, the release and rebuild and the fail-closed drawing of
/// `SnowflakeFoundryGeometryDrawing`.
///
/// Range: the five still levels at tier 0. Cost: 71 frames of 256 × 256 in all. Deterministic on one runtime.
@Suite(.serialized) @MainActor struct SnowflakeFoundryStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The stills, the first level of each band.
    static let stills: [String] = ["sf-001", "sf-021", "sf-041", "sf-061", "sf-081"]
    /// The parts of every solved still: all eleven kinds, six of them dials.
    static let partCount: Int = 16
    /// The least fraction of covered pixels that must have a lit pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be lit.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The least number of pixels that must differ when `kind` is left out (contract §7). Cost: O(1). Deterministic.
    static func leastPixels(_ kind: SnowflakeFoundryScenePartKind) -> Int {
        switch kind {
        case .studs, .seeds:
            return 10
        case .clock, .arms:
            return 60
        case .mould, .rim, .target, .console, .dial, .ice, .verdict:
            return 100
        }
    }

    /// The curriculum entry with level id `id`; a missing one fails the test. Cost: O(entries). Deterministic.
    static func entry(_ id: String, in curriculum: SnowflakeFoundryCurriculum) throws
        -> SnowflakeFoundryCurriculumEntry {
        let found: SnowflakeFoundryCurriculumEntry? = curriculum.entries.first { $0.level.id == id }
        return try #require(found, "no curriculum entry \(id)")
    }

    /// The scene of `entry`'s level at its target rule and last tick, tier 0. Cost: one compile. Deterministic.
    static func scene(_ entry: SnowflakeFoundryCurriculumEntry) throws -> SnowflakeFoundrySceneSnapshot {
        try SnowflakeFoundrySceneCompiler.compile(entry.level, rule: entry.target, tick: entry.level.ticks, tier: 0)
    }

    /// One 256 × 256 offscreen frame of the host's scene. Cost: one frame and one read back. Deterministic.
    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// The still of `snapshot` without the parts of `hidden` (nil: all parts), from a drawing and a context of its own,
    /// which are freed again; `name` heads a failure. Every shown part must have a renderer and nothing may leak.
    /// Cost: one build per part and one frame. Deterministic.
    static func frame(_ snapshot: SnowflakeFoundrySceneSnapshot, without hidden: SnowflakeFoundryScenePartKind? = nil,
                      _ name: String) throws -> StillImage {
        var shown: Int = 0
        for part in snapshot.parts where part.kind != hidden { shown += 1 }
        let drawing: SnowflakeFoundryGeometryDrawing = SnowflakeFoundryGeometryDrawing(snapshot: snapshot)
        drawing.hiddenKindForTesting = hidden
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try still(host)
        #expect(drawing.failureReason == nil, "\(name): \(drawing.failureReason ?? "")")
        #expect(drawing.gpuParts == shown, "\(name): \(drawing.gpuParts) renderers of \(shown)")
        #expect(host.destroyCountingLeaks() == 0, "\(name): leaked GPU objects")
        try #require(image.width == size && image.height == size, "\(name): the still's size")
        return image
    }

    /// The CPU coverage of `snapshot` at 256 × 256 under the scene's camera at aspect 1 (rows top down). Cost:
    /// O(triangles + covered pixels). Deterministic.
    static func coverage(_ snapshot: SnowflakeFoundrySceneSnapshot) -> ProjectedCoverage {
        let camera: OrbitCamera = SnowflakeFoundrySceneCompiler.camera(snapshot, aspect: 1)
        let matrix: Mat4 = camera.projection(aspect: 1) * camera.view()
        let meshes: [Mesh] = snapshot.parts.map { (part: SnowflakeFoundryScenePart) -> Mesh in part.mesh }
        return ProjectedCoverage.mask(meshes, viewProjection: matrix, size: size)
    }

    /// The number of pixels of two images of one size whose R, G or B byte differs. Cost: O(pixels). Deterministic.
    static func differingPixels(_ a: StillImage, _ b: StillImage) -> Int {
        var count: Int = 0
        for offset in stride(from: 0, to: min(a.rgba.count, b.rgba.count), by: 4) {
            for channel in offset..<(offset + 3) where a.rgba[channel] != b.rgba[channel] {
                count += 1
                break
            }
        }
        return count
    }

    // MARK: - Tests

    /// The five stills cover what the CPU projection covers, and drawing leaves the play state unchanged.
    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: SnowflakeFoundryCurriculum = try SnowflakeFoundryCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        for id in Self.stills {
            let entry: SnowflakeFoundryCurriculumEntry = try Self.entry(id, in: curriculum)
            let play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: entry.level)
            let fingerprint: String = play.fingerprint
            let snapshot: SnowflakeFoundrySceneSnapshot = try Self.scene(entry)
            #expect(snapshot.tier == 0 && snapshot.detailTier == 0, "\(id): rows \(snapshot.detailTier)")
            #expect(snapshot.rule == entry.target && snapshot.tick == entry.level.ticks, "\(id)")
            #expect(snapshot.verdict == "solved", "\(id): \(snapshot.verdict ?? "no verdict")")
            #expect(snapshot.parts.count == Self.partCount, "\(id): \(snapshot.parts.count) parts")

            let image: StillImage = try Self.frame(snapshot, id)
            #expect(play.fingerprint == fingerprint, "\(id): compiling and drawing change no play state")
            #expect(SnowflakeFoundryPlay(level: entry.level).fingerprint == fingerprint,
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

    /// Every still changes when the parts of one kind are left out, so each of the eleven kinds is really seen.
    @Test func everyKindIsSeen() throws {
        let curriculum: SnowflakeFoundryCurriculum = try SnowflakeFoundryCurriculum.load()
        for id in Self.stills {
            let snapshot: SnowflakeFoundrySceneSnapshot = try Self.scene(try Self.entry(id, in: curriculum))
            let whole: StillImage = try Self.frame(snapshot, id)
            for kind in SnowflakeFoundryScenePartKind.allCases {
                let name: String = "\(id) without \(kind.rawValue)"
                #expect(snapshot.parts.contains { $0.kind == kind }, "\(name): the still has such a part")
                let image: StillImage = try Self.frame(snapshot, without: kind, name)
                let pixels: Int = Self.differingPixels(whole, image)
                let least: Int = Self.leastPixels(kind)
                print("PROBE still-without \(id) \(kind.rawValue) pixels=\(pixels)")
                #expect(pixels >= least, "\(name): \(pixels) pixels differ, at least \(least) expected")
            }
        }
    }

    /// A release, a memory warning and a new context each free every renderer; the next frame has equal pixels.
    @Test func releaseAndRebuild() throws {
        let curriculum: SnowflakeFoundryCurriculum = try SnowflakeFoundryCurriculum.load()
        let snapshot: SnowflakeFoundrySceneSnapshot = try Self.scene(try Self.entry("sf-001", in: curriculum))
        let parts: Int = snapshot.parts.count
        let drawing: SnowflakeFoundryGeometryDrawing = SnowflakeFoundryGeometryDrawing(snapshot: snapshot)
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
        let curriculum: SnowflakeFoundryCurriculum = try SnowflakeFoundryCurriculum.load()
        let entry: SnowflakeFoundryCurriculumEntry = try Self.entry("sf-021", in: curriculum)
        let play: SnowflakeFoundryPlay = SnowflakeFoundryPlay(level: entry.level)
        let fingerprint: String = play.fingerprint
        let snapshot: SnowflakeFoundrySceneSnapshot = try Self.scene(entry)
        #expect(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: SnowflakeFoundryGeometryDrawing = SnowflakeFoundryGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: SnowflakeFoundryGeometryDrawing = SnowflakeFoundryGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(name: String, drawing: SnowflakeFoundryGeometryDrawing, builds: Int)] = [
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
