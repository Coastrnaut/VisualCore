// HarmonicArchipelagoGoldenFrameTests — feature R03-G04-09 T-R03G0409-017 (agent J) (FR-R03G0409-003, 004, 005,
// 006; SC-R03G0409-002, 003; US2; spec clarifications 1, 2; research D4, D5, D9; data-model.md; contracts/
// regression.md). The picture of Harmonic Archipelago does not drift (iOS simulator only). The bodies are the shared
// ones of R03-G04-09 lift L6 (`GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`,
// `alterationProblems`, `ShaderSourcePins.check` of VisualCoreTestSupport) around `GoldenFrameRender.run`
// (VisualCoreRendering); nothing of the three earlier games' wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `ArchipelagoGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `ArchipelagoGolden.frames` is drawn by `HarmonicArchipelagoLitDrawing`
//     alone (without the glow pass of its effect scene) at its level's target setting (`entry.target`), beat 0
//     (`frame.tick`, `setBeat`, so membrane tick 0), its tier's look (`ArchipelagoLookTable.standard`, whose quality
//     tier the drawing compiles at) and the R03-G04-05 framing (`camera` nil: `HarmonicArchipelagoSceneCompiler.
//     camera`), built as `HarmonicArchipelagoLitStillTests.measure` builds its first draw, off screen at 256 × 256
//     through `GoldenFrameRender.run`. The SHA-256 of the RGBA bytes equals the manifest's pin (a failure names key
//     and tier: `hero tier 0`). One host for all 21 frames; every replaced drawing and the last one hold 0
//     `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the manifest is written to the source
//     fixture next to this file and the test fails on purpose ("regenerated; commit and rerun");
//     `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the expanded vertex stage
//     (`HarmonicArchipelagoShaders.expanded(vertex, named: vertexName)`) and of `expandedFragment(partClass:)` for
//     the four classes (`vertex`, `fragment-island`, `fragment-membrane`, `fragment-stone`, `fragment-storm`; the
//     shared includes `vc/lighting.glsl`, `vc/surface.glsl`, `vc/wave.glsl`, `vc/fit.glsl`, `vc/color.glsl`
//     resolved) equals its pin; a pin "RECORD" prints `PROBE shader-digest <name> <sha256>` and records an issue
//     (fail-closed), so the lead fills it in from the iOS 27.2 run (T-R03G0409-019).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited membrane fragment (`shader fragment-membrane:`, counterexample 1) each give
//     exactly the named failure. Before the manifest is generated the pins are well-formed stand-ins; while the
//     shader pins are "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience

@Suite(.serialized) @MainActor struct HarmonicArchipelagoGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The fragment sources pinned, by name, in `ArchipelagoPartClass` order (island 0, membrane 1, stone 2, storm 3).
    static let fragmentClasses: [(name: String, partClass: ArchipelagoPartClass)] = [
        ("fragment-island", .island), ("fragment-membrane", .membrane), ("fragment-stone", .stone),
        ("fragment-storm", .storm),
    ]
    /// The pin name of the expanded vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the edited source of the alteration test (counterexample 1: the held membrane's core).
    static let editedPinName: String = "fragment-membrane"
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0409-019"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded from the
    /// iOS 27.2 run of 2026-12-04 (T-R03G0409-019).
    static let pinnedShaderDigests: [String: String] = [
        "vertex":
            "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "fragment-island":
            "53a7cfe18ce5099b72a8cdbb8dd35b52aca6dfcbb65c6e880cac7340c01e7097",
        "fragment-membrane":
            "dc057be113cec0a90d761aacd60dd40d1837ac7ef7d15f7595b83c3c9831ab55",
        "fragment-stone":
            "c343798111c8c91dd7f43d2dc13a7f7bc96cace5a663cd32706d43b2223b0448",
        "fragment-storm":
            "b543f28421a84907c5023fb4764e28a661cc357477aca70710fa3457d8b1a25e",
    ]

    // MARK: - Helpers

    /// The manifest's frames as raw JSON values from the test bundle, or a named reason.
    static func loadManifest() -> Result<[String: Any], GoldenManifestError> {
        RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                    folder: RegressionFixtures.fixturesFolder)
    }

    /// The pinned digests by key, or nil after recording why the manifest is unusable.
    static func pins() -> [String: String]? {
        switch RegressionFixtures.manifestPins(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                               folder: RegressionFixtures.fixturesFolder) {
        case .failure(let error):
            Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
            return nil
        case .success(let pins):
            return pins
        }
    }

    /// The keys of the golden set.
    static func wantedKeys() -> Set<String> {
        var wanted: Set<String> = []
        for frame in ArchipelagoGolden.frames { wanted.insert(frame.key) }
        return wanted
    }

    /// The golden set as (key, tier) pairs, in frame order.
    static func keyTiers() -> [(key: String, tier: Int)] {
        var pairs: [(key: String, tier: Int)] = []
        for frame in ArchipelagoGolden.frames { pairs.append((frame.key, frame.tier)) }
        return pairs
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the target setting, its tier's look (the drawing
    /// compiles the snapshot at the look's quality tier), the beat `frame.tick` (0) and the framing camera (nil),
    /// built as `HarmonicArchipelagoLitStillTests.measure` builds its first draw.
    static func drawing(_ frame: GoldenFrame,
                        curriculum: ArchipelagoCurriculum) throws -> HarmonicArchipelagoLitDrawing {
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(frame.level,
                                                                                         in: curriculum)
        let look: ArchipelagoLook = try HarmonicArchipelagoLitStillTests.look(frame.tier)
        let drawing: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(
            level: entry.level, settings: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(frame.tick)
        return drawing
    }

    /// The drawing's own checks of one frame: no refused scene, every membrane coloured, the beat and tier asked
    /// for, the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: HarmonicArchipelagoLitDrawing) -> [String] {
        var problems: [String] = []
        let label: String = shot(frame).label
        if let reason = drawing.sceneReason { problems.append("\(label): scene \(reason)") }
        if let reason = drawing.interferenceReason { problems.append("\(label): interference \(reason)") }
        if drawing.beat != frame.tick { problems.append("\(label): beat \(drawing.beat), not \(frame.tick)") }
        if drawing.look.tier != frame.tier { problems.append("\(label): look tier \(drawing.look.tier)") }
        if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
        return problems
    }

    /// The five game shader sources by pin name: the expanded vertex stage, then each fragment with its includes
    /// resolved.
    static func shaderSources() -> [(name: String, text: String)] {
        var sources: [(name: String, text: String)] = []
        do {
            let vertex: String = try HarmonicArchipelagoShaders.expanded(HarmonicArchipelagoShaders.vertex,
                                                                         named: HarmonicArchipelagoShaders.vertexName)
            sources.append((vertexPinName, vertex))
        } catch {
            Issue.record("\(vertexPinName): the vertex stage does not expand: \(error)")
        }
        for item in fragmentClasses {
            do {
                let text: String = try HarmonicArchipelagoShaders.expandedFragment(partClass: item.partClass)
                sources.append((item.name, text))
            } catch {
                Issue.record("\(item.name): the fragment does not expand: \(error)")
            }
        }
        return sources
    }

    // MARK: - T-R03G0409-017: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = ArchipelagoGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(wanted: Self.wantedKeys(),
                                                             manifest: { Self.loadManifest() })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0409-017: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let frames: [GoldenFrame] = ArchipelagoGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let pinned: [String: String]? = writing ? [:] : Self.pins()
        guard let pinned else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> HarmonicArchipelagoLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: HarmonicArchipelagoLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: HarmonicArchipelagoLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: HarmonicArchipelagoLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: HarmonicArchipelagoLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) beat=\(drawing.beat) "
                    + "sha256=\(digest)"
            })
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        let fixture: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
        let issues: [String] = try GoldenManifest.checkOrWrite(digests: result.digests, frames: Self.keyTiers(),
                                                               pins: pinned, fixture: fixture, writing: writing)
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0409-017: the five shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let sources: [(name: String, text: String)] = Self.shaderSources()
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(Self.fragmentClasses.count == ArchipelagoPartClass.allCases.count,
                "every part class has a pinned fragment")
        for source in sources {
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0409-017: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let committed: [String: String]
        if RegressionFixtures.writingGoldens {
            committed = [:]
        } else {
            switch Self.loadManifest() {
            case .failure:
                committed = [:]
            case .success(let raw):
                committed = GoldenManifest.pins(raw)
            }
        }
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed, wanted: Self.wantedKeys())
        let membrane: String = try HarmonicArchipelagoShaders.expandedFragment(partClass: .membrane)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: Self.keyTiers(), pins: pins, extraKey: GoldenFrameSet.key(level: "ha-099", tier: 0),
            heroKey: GoldenFrameSet.heroKey, shader: (name: Self.editedPinName, text: membrane),
            shaderPins: Self.pinnedShaderDigests, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
