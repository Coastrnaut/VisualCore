// PrismSymphonyGoldenFrameTests — feature R03-G03-09 T-R03G0309-015 (agent H) (FR-R03G0309-004, 005, 006;
// SC-R03G0309-003; US2; spec clarifications 1, 2; contracts/regression.md). The picture of Prism Symphony does not
// drift (iOS simulator only); the manifest, fixture, render-loop and shader checks are the shared `GoldenManifest`,
// `RegressionFixtures`, `ShaderSourcePins` (VisualCoreTestSupport) and `GoldenFrameRender` (VisualCoreRendering):
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `PrismGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `PrismGolden.frames` is drawn by `PrismSymphonyLitDrawing` alone
//     (without the glow pass of `PrismSymphonyPresentation`) at its level's target setting (`entry.target`), beat 0
//     (`frame.tick`, `setBeat`), its tier's look (`PrismLookTable.standard`) and the R03-G03-05 framing (`camera` nil:
//     `PrismSymphonySceneCompiler.camera`), built as `PrismSymphonyLitStillTests.measure` builds its frame without
//     glow, off screen at 256 × 256 through `GoldenFrameRender.run`. The SHA-256 of the RGBA bytes equals the
//     manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21 frames; every replaced drawing
//     and the last one hold 0 `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the manifest is
//     written to the source fixture next to this file (`GoldenManifest.text`) and the test fails on purpose
//     ("regenerated; commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the expanded vertex stage
//     (`PrismSymphonyShaders.expanded(vertex, named: vertexName)`) and of `expandedFragment(partClass:)` for the four
//     classes (`vertex`, `fragment-voice`, `fragment-prism`, `fragment-ring`, `fragment-link`; includes resolved)
//     equals its pin; a pin "RECORD" prints `PROBE shader-pin <name> <sha256>` and records an issue
//     (fail-closed), so the lead fills it in from the iOS 27.2 run (T-R03G0309-017).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited prism fragment (`shader fragment-prism:`, counterexample 1) each give exactly the
//     named failure.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
// R03-G04-09 T-R03G0409-008 (agent E) (research D9, lift L6): the manifest naming, compare-or-write, shader pin and
// alteration bodies are the shared `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`,
// `alterationProblems` and `ShaderSourcePins.check` (probe `shader-pin`); the local `loadManifest` and `pins` are gone.
// Every printed PROBE line and recorded issue text is unchanged.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PrismSymphonyExperience

@Suite(.serialized) @MainActor struct PrismSymphonyGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The fragment sources pinned, by name, in `PrismPartClass` order (voice 0, prism 1, ring 2, link 3).
    static let fragmentClasses: [(name: String, partClass: PrismPartClass)] = [
        ("fragment-voice", .voice), ("fragment-prism", .prism), ("fragment-ring", .ring), ("fragment-link", .link),
    ]
    /// The pin name of the expanded vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the edited source of the alteration test (counterexample 1).
    static let editedPinName: String = "fragment-prism"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded from the
    /// iOS 27.2 run of 2026-12-04 (T-R03G0309-017).
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "fragment-voice": "73ebbcd23faaac6e82170bc229308bbdccfc06df440e6029700a52a3d3f156b8",
        "fragment-prism": "3c4763cf4799820d7c404fda0e6198eb733ff7fd906c55f1ea8323cc7926ced3",
        "fragment-ring": "461e3818eb44b555eeb62745ba909157682c74aa9142f3a602ccfcf49ed5a1d0",
        "fragment-link": "7ab421d6471e8463713823a081fd63551e10aa9c94269f821134bb0b4fe832d0",
    ]

    // MARK: - Helpers

    /// The keys of the golden set.
    static func wantedKeys() -> Set<String> {
        var wanted: Set<String> = []
        for frame in PrismGolden.frames { wanted.insert(frame.key) }
        return wanted
    }

    /// The golden set as (key, tier) pairs, in frame order, for `GoldenManifest.mismatches`.
    static func keyTiers() -> [(key: String, tier: Int)] {
        var pairs: [(key: String, tier: Int)] = []
        for frame in PrismGolden.frames { pairs.append((frame.key, frame.tier)) }
        return pairs
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the target setting, compiled at its tier, its tier's
    /// look, the beat `frame.tick` (0) and the framing camera (nil), built as `PrismSymphonyLitStillTests.measure`
    /// builds its first draw.
    static func drawing(_ frame: GoldenFrame, curriculum: PrismCurriculum) throws -> PrismSymphonyLitDrawing {
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(frame.level, in: curriculum)
        let snapshot: PrismSceneSnapshot = try PrismSymphonyLitStillTests.scene(entry, tier: frame.tier)
        let look: PrismLook = try PrismLookTable.standard.tier(frame.tier)
        let drawing: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: entry.level,
                                                                       settings: entry.target, look: look,
                                                                       reduceFlashing: false)
        drawing.setBeat(frame.tick)
        return drawing
    }

    /// The five game shader sources by pin name: the expanded vertex stage, then each fragment with its includes
    /// resolved.
    static func shaderSources() -> [(name: String, text: String)] {
        var sources: [(name: String, text: String)] = []
        do {
            let vertex: String = try PrismSymphonyShaders.expanded(PrismSymphonyShaders.vertex,
                                                                   named: PrismSymphonyShaders.vertexName)
            sources.append((vertexPinName, vertex))
        } catch {
            Issue.record("\(vertexPinName): the vertex stage does not expand: \(error)")
        }
        for item in fragmentClasses {
            do {
                let text: String = try PrismSymphonyShaders.expandedFragment(partClass: item.partClass)
                sources.append((item.name, text))
            } catch {
                Issue.record("\(item.name): the fragment does not expand: \(error)")
            }
        }
        return sources
    }

    // MARK: - T-R03G0309-015: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(
            wanted: Self.wantedKeys(),
            manifest: { () -> Result<[String: Any], GoldenManifestError> in
                RegressionFixtures.manifest(bundle: Bundle.module)
            })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0309-015: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        var pinned: [String: String] = [:]
        if !writing {
            switch RegressionFixtures.manifestPins(bundle: Bundle.module) {
            case .failure(let error):
                Issue.record(Comment(rawValue: RegressionFixtures.manifestIssue(error)))
                return
            case .success(let pins):
                pinned = pins
            }
        }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> PrismSymphonyLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: PrismSymphonyLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: PrismSymphonyLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: PrismSymphonyLitDrawing) -> [String] in
                var problems: [String] = []
                let label: String = Self.shot(frame).label
                if let reason = drawing.coloringReason { problems.append("\(label): colouring \(reason)") }
                if drawing.beat != 0 { problems.append("\(label): beat \(drawing.beat), not 0") }
                if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
                return problems
            },
            probe: { (frame: GoldenFrame, drawing: PrismSymphonyLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) beat=\(drawing.beat) "
                    + "sha256=\(digest)"
            })
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        let fixture: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
        let tail: [String] = try GoldenManifest.checkOrWrite(digests: result.digests, frames: Self.keyTiers(),
                                                             pins: pinned, fixture: fixture, writing: writing)
        for issue in tail {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0309-015: the five shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let sources: [(name: String, text: String)] = Self.shaderSources()
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(Self.fragmentClasses.count == PrismPartClass.allCases.count, "every part class has a pinned fragment")
        for source in sources {
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
        }
        let issues: [String] = ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests,
                                                      probe: ShaderSourcePins.pinProbe)
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0309-015: the manifest, frame and shader alteration kinds

    @Test func goldenAlterationsAreNamed() throws {
        // The in-memory copy: the committed pins when they name every frame, otherwise (before the lead generates
        // the manifest, or under the write switch) a well-formed stand-in digest per key.
        var committed: [String: String] = [:]
        if !RegressionFixtures.writingGoldens, case .success(let loaded) = RegressionFixtures.manifestPins(
            bundle: Bundle.module) {
            committed = loaded
        }
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed, wanted: Self.wantedKeys())

        // A missing, extra and malformed entry and an altered hero digest (`hero tier 0`) are named; an edit of the
        // prism fragment names `shader fragment-prism` (counterexample 1): against the pinned table once it is
        // recorded (skipped while every pin is still "RECORD", before T-R03G0309-017), and against an in-memory pin.
        let prism: String = try PrismSymphonyShaders.expandedFragment(partClass: .prism)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: Self.keyTiers(), pins: pins, extraKey: GoldenFrameSet.key(level: "ps-099", tier: 0),
            heroKey: GoldenFrameSet.heroKey, shader: (name: Self.editedPinName, text: prism),
            shaderPins: Self.pinnedShaderDigests, recordTask: "T-R03G0309-017")
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
