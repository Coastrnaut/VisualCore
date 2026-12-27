// GeodeLocksmithStillTests — feature R03-G25-04 T-R03G2504-026 (SC-R03G2504-006; FR-R03G2504-011; US4-2, US5-1, US5-2,
// US5-3; E11; spec §GL-still acceptance; contract
// specs/r03-g25-04-procedural-geometry-scene-compiler/contracts/scene.md §1, §7, §8). Real GL stills of the compiled
// scene, drawn off screen through `RenderHost.renderOffscreen` with `GeodeLocksmithGeometryDrawing`, in the shape of
// the still tests of Aurora Geode (R03-G23-04):
//   - stillsMatchTheCPUCoverage: the nine stills of the spec in its order, gl-093 first, 256 × 256, black clear colour.
//     The CPU reference is the shared `ProjectedCoverage.mask` of every part mesh under the scene's camera; its
//     `ratios(lit:)` must give drawn ≥ 0.95 (covered pixels with a lit pixel within 1 px) and stray ≤ 0.02 (lit pixels
//     outside the mask dilated by 1 px). Prints `PROBE still <name> <runtime> sha256=<hex>` (of the PNG bytes) and
//     `PROBE still-coverage <name> <runtime> covered <n> drawn <r> stray <r>`. A PNG is written, as <name>.png, only
//     when `VC_WRITE_STILLS` names a folder (exported to the test runner as `TEST_RUNNER_VC_WRITE_STILLS`, never in an
//     argv).
//   - everyKindIsSeen: each still again without the parts of one kind and with the same camera (a copy of the snapshot
//     with the whole scene's bounds). Of the pixels where `ProjectedCoverage.nearest` has that kind in front there is
//     at least one, and at least half differ in a colour channel. Prints `PROBE still-kind <name> <kind> front=<n>
//     differ=<n>`. The first condition is needed: a hidden kind would pass with 0 of 0.
//   - releaseAndRebuild: `releaseGPU()`, the system memory warning and `RenderHost.recreateContext()` each leave 0
//     renderers; the next frame rebuilds every part from the CPU snapshot with equal pixels. `update` builds exactly
//     the parts whose mesh differs or is new, and an equal snapshot none.
//   - failureDrawsNothingPartial: a forced setup failure and a forced build failure (after 2 builds) set
//     `failureReason`, leave 0 renderers and draw only the clear colour; the play fingerprint is unchanged.
// The coverage compares outlines only, and the outline is always the geode's: it cannot show a missing part. That is
// why the second measure stands beside it. Neither number says that a picture is easy to read; the nine PNGs are
// looked at in T-R03G2504-034.
// Shared pieces, none copied: the pixel test, the PNG writer, the probe line and the leak count are `StillProbe`'s and
// `RenderHost.destroyCountingLeaks()` of VisualCoreRendering, the write switch is `RegressionFixtures.stillsFolder` of
// VisualCoreTestSupport. Serialized on the main actor (one GL context at a time); no wall-clock assertion. Simulator
// frames are never device evidence.
#if os(iOS)
import Foundation
import GeodeLocksmithCore
import Testing
import UIKit
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import GeodeLocksmithExperience
@testable import GeodeLocksmithScene

/// One still of the spec: a level at its start or target on one tier.
struct GeodeLocksmithStill: Sendable {
    /// The level's id.
    let id: String
    /// Whether the level stands at its target, else at its start.
    let atTarget: Bool
    /// The quality tier.
    let tier: Int
    /// The parts and so the renderers of the scene.
    let parts: Int
    /// The physical judgement's text.
    let verdict: String

    /// The still's name in the probe lines and of its file: the id, with "-start" at the start.
    var name: String { atTarget ? id : id + "-start" }
}

/// The GL stills, the frames without one kind, the release and rebuild and the fail-closed drawing of
/// `GeodeLocksmithGeometryDrawing`.
///
/// Range: the nine stills. Cost: 85 frames of 256 × 256 in all. Deterministic on one runtime.
@Suite("GeodeLocksmithStillTests", .serialized) @MainActor
struct GeodeLocksmithStillTests {
    /// The still edge in pixels.
    static let size: Int = 256
    /// The nine stills in the spec's order: the fullest level on the coarsest tier first.
    static let stills: [GeodeLocksmithStill] = [
        GeodeLocksmithStill(id: "gl-093", atTarget: true, tier: 3, parts: 11, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-100", atTarget: true, tier: 3, parts: 11, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-001", atTarget: true, tier: 0, parts: 9, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-021", atTarget: true, tier: 0, parts: 9, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-041", atTarget: true, tier: 0, parts: 9, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-061", atTarget: true, tier: 0, parts: 11, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-081", atTarget: true, tier: 0, parts: 11, verdict: "solved"),
        GeodeLocksmithStill(id: "gl-001", atTarget: false, tier: 0, parts: 10, verdict: "missing:1.0"),
        GeodeLocksmithStill(id: "gl-003", atTarget: false, tier: 0, parts: 10, verdict: "excess:-2.1"),
    ]
    /// The least fraction of covered pixels that must have a lit pixel within 1 px.
    static let leastDrawn: Double = 0.95
    /// The largest fraction of pixels outside the 1-px dilated mask that may be lit.
    static let mostStray: Double = 0.02

    // MARK: - Helpers

    /// The curriculum entry with level id `id`; a missing one fails the test. Cost: O(entries). Deterministic.
    static func entry(_ id: String, in curriculum: GeodeLocksmithCurriculum) throws -> GeodeLocksmithCurriculumEntry {
        let found: GeodeLocksmithCurriculumEntry? = curriculum.entries.first {
            (entry: GeodeLocksmithCurriculumEntry) -> Bool in entry.level.id == id
        }
        return try #require(found, "no curriculum entry \(id)")
    }

    /// The scene of `still`; it must have the spec's parts and judgement. Cost: one compile. Deterministic.
    static func scene(_ still: GeodeLocksmithStill,
                      in curriculum: GeodeLocksmithCurriculum) throws -> GeodeLocksmithSceneSnapshot {
        let entry: GeodeLocksmithCurriculumEntry = try Self.entry(still.id, in: curriculum)
        let setting: GeodeLocksmithState = still.atTarget ? entry.target : entry.level.startState
        let snapshot: GeodeLocksmithSceneSnapshot = try GeodeLocksmithSceneCompiler.compile(
            entry.level, setting: setting, tier: still.tier)
        try #require(snapshot.detailTier == still.tier, "\(still.name): row \(snapshot.detailTier)")
        try #require(snapshot.parts.count == still.parts, "\(still.name): \(snapshot.parts.count) parts")
        try #require(snapshot.verdict == still.verdict, "\(still.name): \(snapshot.verdict)")
        return snapshot
    }

    /// `snapshot` without the parts of `kind` and with everything else, the camera's bounds included, unchanged.
    /// Cost: O(parts). Deterministic.
    static func without(_ kind: GeodeLocksmithScenePartKind,
                        _ snapshot: GeodeLocksmithSceneSnapshot) -> GeodeLocksmithSceneSnapshot {
        let parts: [GeodeLocksmithScenePart] = snapshot.parts.filter {
            (part: GeodeLocksmithScenePart) -> Bool in part.kind != kind
        }
        return GeodeLocksmithSceneSnapshot(
            fingerprint: snapshot.fingerprint, setting: snapshot.setting, tier: snapshot.tier,
            detailTier: snapshot.detailTier, parts: parts, rings: snapshot.rings, cutNormal: snapshot.cutNormal,
            cutOffset: snapshot.cutOffset, verdict: snapshot.verdict, readout: snapshot.readout,
            judgement: snapshot.judgement, vertexCount: snapshot.vertexCount, drawCalls: parts.count,
            boundsCentre: snapshot.boundsCentre, boundsRadius: snapshot.boundsRadius)
    }

    /// One 256 × 256 offscreen frame of the host's scene. Cost: one frame and one read back. Deterministic.
    static func still(_ host: RenderHost) throws -> StillImage {
        try host.renderOffscreen(width: size, height: size, time: 0)
    }

    /// The still of `snapshot` from a drawing and a context of its own, which are freed again; `name` heads a failure.
    /// Every part must have a renderer and nothing may leak. Cost: one build per part and one frame. Deterministic.
    static func frame(_ snapshot: GeodeLocksmithSceneSnapshot, _ name: String) throws -> StillImage {
        let drawing: GeodeLocksmithGeometryDrawing = GeodeLocksmithGeometryDrawing(snapshot: snapshot)
        let host: RenderHost = try RenderHost(scene: drawing)
        let image: StillImage = try still(host)
        #expect(drawing.failureReason == nil, "\(name): \(drawing.failureReason ?? "")")
        #expect(drawing.gpuParts == snapshot.parts.count, "\(name): \(drawing.gpuParts) renderers")
        #expect(host.destroyCountingLeaks() == 0, "\(name): leaked GPU objects")
        try #require(image.width == size && image.height == size, "\(name): the still's size")
        try #require(image.rgba.count == size * size * 4, "\(name): the still's bytes")
        return image
    }

    /// The scene's camera at aspect 1 as one matrix. Cost: O(1). Deterministic.
    static func matrix(_ snapshot: GeodeLocksmithSceneSnapshot) -> Mat4 {
        let camera: OrbitCamera = GeodeLocksmithSceneCompiler.camera(snapshot, aspect: 1)
        return camera.projection(aspect: 1) * camera.view()
    }

    /// The meshes of `snapshot` in part order. Cost: O(parts). Deterministic.
    static func meshes(_ snapshot: GeodeLocksmithSceneSnapshot) -> [Mesh] {
        snapshot.parts.map { (part: GeodeLocksmithScenePart) -> Mesh in part.mesh }
    }

    /// Whether pixel `pixel` of two images of one size differs in its R, G or B byte. Cost: O(1). Deterministic.
    static func differs(_ a: StillImage, _ b: StillImage, pixel: Int) -> Bool {
        for channel in (4 * pixel)..<(4 * pixel + 3) where a.rgba[channel] != b.rgba[channel] { return true }
        return false
    }

    /// The parts of `after` that `before` does not have with an equal mesh. Cost: O(vertices). Deterministic.
    static func newParts(_ before: GeodeLocksmithSceneSnapshot, _ after: GeodeLocksmithSceneSnapshot) -> Int {
        var held: [GeodeLocksmithScenePartKey: Mesh] = [:]
        for part in before.parts { held[GeodeLocksmithScenePartKey(kind: part.kind, index: part.index)] = part.mesh }
        var count: Int = 0
        for part in after.parts
        where held[GeodeLocksmithScenePartKey(kind: part.kind, index: part.index)] != part.mesh { count += 1 }
        return count
    }

    // MARK: - Tests

    /// The nine stills cover what the CPU projection covers, and drawing leaves the play state unchanged.
    @Test func stillsMatchTheCPUCoverage() throws {
        let curriculum: GeodeLocksmithCurriculum = try GeodeLocksmithCurriculum.load()
        let runtime: String = UIDevice.current.systemVersion
        let folder: String? = RegressionFixtures.stillsFolder
        for item in Self.stills {
            let name: String = item.name
            let play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: try Self.entry(item.id, in: curriculum).level)
            let fingerprint: String = play.fingerprint
            let snapshot: GeodeLocksmithSceneSnapshot = try Self.scene(item, in: curriculum)
            let image: StillImage = try Self.frame(snapshot, name)
            #expect(play.fingerprint == fingerprint, "\(name): compiling and drawing change no play state")
            #expect(GeodeLocksmithPlay(level: play.level).fingerprint == fingerprint, "\(name): a fresh play is equal")

            let mask: ProjectedCoverage = ProjectedCoverage.mask(Self.meshes(snapshot),
                                                                 viewProjection: Self.matrix(snapshot),
                                                                 size: Self.size)
            var lit: [Bool] = [Bool](repeating: false, count: Self.size * Self.size)
            for pixel in lit.indices { lit[pixel] = StillProbe.isLit(image.rgba, offset: pixel * 4) }
            let ratios: (drawn: Double, stray: Double) = mask.ratios(lit: lit)
            print("PROBE still-coverage \(name) \(runtime) covered \(mask.count) drawn \(ratios.drawn) "
                  + "stray \(ratios.stray)")
            #expect(mask.count > 0, "\(name): the CPU projection covers no pixel")
            #expect(ratios.drawn >= Self.leastDrawn, "\(name): drawn \(ratios.drawn) of the covered pixels")
            #expect(ratios.stray <= Self.mostStray, "\(name): stray \(ratios.stray) of the empty pixels")

            let hex: String = try StillProbe.record(image, id: name, folder: folder)
            print(StillProbe.line(probe: "still", id: "\(name) \(runtime)", sha256: hex))
        }
    }

    /// Where the CPU projection has a kind in front, the picture changes when the parts of that kind are left out.
    @Test func everyKindIsSeen() throws {
        let curriculum: GeodeLocksmithCurriculum = try GeodeLocksmithCurriculum.load()
        for item in Self.stills {
            let snapshot: GeodeLocksmithSceneSnapshot = try Self.scene(item, in: curriculum)
            let whole: StillImage = try Self.frame(snapshot, item.name)
            let front: [Int] = ProjectedCoverage.nearest(Self.meshes(snapshot), viewProjection: Self.matrix(snapshot),
                                                         size: Self.size).meshes
            var met: Int = 0
            for kind in GeodeLocksmithScenePartKind.allCases {
                guard snapshot.parts.contains(where: { (part: GeodeLocksmithScenePart) -> Bool in part.kind == kind })
                else {
                    #expect(kind == .fault && item.verdict == "solved", "\(item.name) has no \(kind.rawValue)")
                    continue
                }
                met += 1
                let name: String = "\(item.name) without \(kind.rawValue)"
                let image: StillImage = try Self.frame(Self.without(kind, snapshot), name)
                var seen: Int = 0
                var changed: Int = 0
                for (pixel, part) in front.enumerated() where part >= 0 && snapshot.parts[part].kind == kind {
                    seen += 1
                    if Self.differs(whole, image, pixel: pixel) { changed += 1 }
                }
                print("PROBE still-kind \(item.name) \(kind.rawValue) front=\(seen) differ=\(changed)")
                #expect(seen > 0, "\(name): the kind is never in front")
                #expect(2 * changed >= seen, "\(name): \(changed) of \(seen) pixels differ")
            }
            #expect(met == (item.verdict == "solved" ? 7 : 8), "\(item.name): \(met) kinds")
        }
    }

    /// A release, a memory warning and a new context each free every renderer and the next frame has equal pixels;
    /// `update` builds only what changed.
    @Test func releaseAndRebuild() throws {
        let curriculum: GeodeLocksmithCurriculum = try GeodeLocksmithCurriculum.load()
        let start: GeodeLocksmithSceneSnapshot = try Self.scene(Self.stills[7], in: curriculum)
        let target: GeodeLocksmithSceneSnapshot = try Self.scene(Self.stills[2], in: curriculum)
        try #require(start.fingerprint == target.fingerprint, "both scenes are gl-001's")
        let parts: Int = start.parts.count
        let drawing: GeodeLocksmithGeometryDrawing = GeodeLocksmithGeometryDrawing(snapshot: start)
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

        let changed: Int = Self.newParts(start, target)
        try #require(changed > 0 && changed < target.parts.count, "\(changed) parts differ between start and target")
        let before: Int = drawing.partBuilds
        drawing.update(target)
        let moved: StillImage = try Self.still(host)
        #expect(moved != first, "the target looks different")
        #expect(drawing.gpuParts == target.parts.count, "the fault's renderer is gone")
        #expect(drawing.partBuilds == before + changed, "only new and changed parts are built")
        drawing.update(target)
        let again: StillImage = try Self.still(host)
        #expect(again == moved, "an equal snapshot gives equal pixels")
        #expect(drawing.partBuilds == before + changed, "an equal snapshot builds nothing")
        #expect(drawing.failureReason == nil)
        #expect(host.destroyCountingLeaks() == 0, "leaked GPU objects")
    }

    /// A forced setup failure and a forced build failure report their reason, hold nothing, draw only black and leave
    /// the play state unchanged.
    @Test func failureDrawsNothingPartial() throws {
        let curriculum: GeodeLocksmithCurriculum = try GeodeLocksmithCurriculum.load()
        let item: GeodeLocksmithStill = Self.stills[3]
        let play: GeodeLocksmithPlay = GeodeLocksmithPlay(level: try Self.entry(item.id, in: curriculum).level)
        let fingerprint: String = play.fingerprint
        let snapshot: GeodeLocksmithSceneSnapshot = try Self.scene(item, in: curriculum)
        try #require(snapshot.parts.count > 2, "the build failure needs more than two parts")

        let setupFailure: GeodeLocksmithGeometryDrawing = GeodeLocksmithGeometryDrawing(snapshot: snapshot)
        setupFailure.failSetupForTesting = true
        let buildFailure: GeodeLocksmithGeometryDrawing = GeodeLocksmithGeometryDrawing(snapshot: snapshot)
        buildFailure.failAfterBuildsForTesting = 2
        let cases: [(name: String, drawing: GeodeLocksmithGeometryDrawing, builds: Int)] = [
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
