// ColorAlchemySpiresGoldenFrameTests — feature R03-G05-09 T-R03G0509-017 (agent C) (US2; spec clarifications 1, 2;
// research P1, D2, D4, D5, D9; data-model.md; contracts/regression.md). The picture of Color Alchemy Spires does not
// drift (iOS simulator only). The scaffolding is the shared lift `GoldenFrameSuite` (key tiers, wanted keys, the
// committed pins, the shader source list) of VisualCoreTestSupport; the bodies are the shared
// `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`, `alterationProblems` and
// `ShaderSourcePins.check` around `GoldenFrameRender.run` (VisualCoreRendering); nothing of an earlier game's
// wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `SpireGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `SpireGolden.frames` is drawn by `ColorAlchemySpiresLitDrawing`
//     alone (without the glow pass of its effect scene) at its level's stored target stacking (`entry.target`),
//     beat 0 (`frame.tick`, `setBeat`), clues off (`setClues(false)`), no highlight, its tier's look
//     (`SpireLookTable.standard`, whose quality tier the drawing compiles at) and the R03-G05-05 framing (`camera`
//     nil: `ColorAlchemySpiresSceneCompiler.camera`), built as `ColorAlchemySpiresLitStillTests.measure` builds its
//     first draw, off screen at 256 × 256 through `GoldenFrameRender.run`. The SHA-256 of the RGBA bytes equals the
//     manifest's pin (a failure names key and tier: `hero tier 0`). One host for all 21 frames; every replaced
//     drawing and the last one hold 0 `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the
//     manifest is written to the source fixture next to this file and the test fails on purpose ("regenerated;
//     commit and rerun"); `VC_WRITE_STILLS` naming a folder writes golden-<key>.png there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 11 expanded game shader sources (research P1): the part vertex
//     stage (`vertex`), the backdrop vertex stage (`backdrop-vertex`) and the nine fragment programs `fragment-0` …
//     `fragment-8` by program class (0 spire, 1 rock, 2 beam, 3 backdrop, 4 … 6 the highlight variants, 7 and 8 the
//     beam clue variants), each exactly the text the drawing compiles (`programSource(classIndex:)`), the shared
//     `vc/…` includes resolved, equals its pin; a pin "RECORD" prints `PROBE shader-digest <name> <sha256>` and
//     records an issue (fail-closed), so the lead fills it in from the iOS 27.2 run (T-R03G0509-019).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited beam fragment (`shader fragment-2:`, counterexample 1) each give exactly the
//     named failure. Before the manifest is generated the pins are well-formed stand-ins; while the shader pins are
//     "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import ColorAlchemySpiresExperience

@Suite(.serialized) @MainActor struct ColorAlchemySpiresGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The number of fragment programs pinned: the nine program classes 0 … 8.
    static let fragmentCount: Int = 9
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The program class of the edited source of the alteration test (counterexample 1: the held beam's core).
    static let editedProgram: Int = ColorAlchemySpiresShaders.beamProgram
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0509-019"
    /// The level id of the extra key of the alteration test (not in the golden set).
    static let extraLevel: String = "cas-099"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved); "RECORD" until the
    /// iOS 27.2 run of T-R03G0509-019 fills them from its `PROBE shader-digest` lines.
    static let pinnedShaderDigests: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "fragment-0": "4bb18c44eca88762f079e800deb3bb2f4e3a406b0f4a9891c15240d9b7976a94",
        "fragment-1": "972128942e744edcdc06bf136cdf3935bf2e4d82d9cb08ee8f13c59b0dd28cb5",
        "fragment-2": "536092dc95dd582acf506642f5006364e14f39fba20caeed1a5f0787f9156b52",
        "fragment-3": "20d78bb59872012713d1fe2b64086c54be52a2ddbe6115c868d9fb0fffd8476b",
        "fragment-4": "8ef85085ea88800644b422c55ace245fa2ce6c2cb0600533cca8647774138fcb",
        "fragment-5": "b3328405f3098cc1231db80023c0ee02f1828acced76b8dd764c22ed1aacd7cd",
        "fragment-6": "1fde8e66ad8e7ac846e36ec1d7716adcdfeb8880d1b4f01cbedcb2a3cb73a1f5",
        "fragment-7": "51efc3ddd769245b147a3b38f764e6056432128bd630cfc58981ff394f8b4d09",
        "fragment-8": "ca94acc0d12ca03a97672706bcb0c0d860520d6c321d222cb684f981411d1f63",
    ]

    // MARK: - Helpers

    /// The pin name of fragment program class `program`: "fragment-<program>".
    static func fragmentPinName(_ program: Int) -> String {
        "fragment-\(program)"
    }

    /// The fragment programs pinned, by pin name and program class, in class order 0 … 8.
    static func fragmentPrograms() -> [(name: String, partClass: Int)] {
        var programs: [(name: String, partClass: Int)] = []
        for program in 0..<fragmentCount {
            programs.append((name: fragmentPinName(program), partClass: program))
        }
        return programs
    }

    /// The expanded fragment of program class `program`, as the drawing's program table expands it: the backdrop
    /// fragment for class 3, else `fragment(program:)`, each under its `fragmentName(program:)`.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedFragment(_ program: Int) throws -> String {
        if program == ColorAlchemySpiresShaders.backdropProgram {
            return try ColorAlchemySpiresShaders.expanded(ColorAlchemySpiresShaders.backdropFragment,
                                                          named: ColorAlchemySpiresShaders.backdropFragmentName)
        }
        return try ColorAlchemySpiresShaders.expanded(ColorAlchemySpiresShaders.fragment(program: program),
                                                      named: ColorAlchemySpiresShaders.fragmentName(program: program))
    }

    /// The manifest's frames as raw JSON values from the test bundle, or a named reason.
    static func loadManifest() -> Result<[String: Any], GoldenManifestError> {
        RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                    folder: RegressionFixtures.fixturesFolder)
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the stored target stacking, its tier's look (the
    /// drawing compiles the snapshot at the look's quality tier), the beat `frame.tick` (0), clues off, no highlight
    /// and the framing camera (nil), built as `ColorAlchemySpiresLitStillTests.measure` builds its first draw.
    static func drawing(_ frame: GoldenFrame, curriculum: SpireCurriculum) throws -> ColorAlchemySpiresLitDrawing {
        let entry: SpireCurriculumEntry = try ColorAlchemySpiresLitStillTests.entry(frame.level, in: curriculum)
        let look: SpireLook = try ColorAlchemySpiresLitStillTests.look(frame.tier)
        let drawing: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(
            level: entry.level, stacks: entry.target, look: look, reduceFlashing: false)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        return drawing
    }

    /// The drawing's own checks of one frame: no refused scene, every disc coded, the beat and tier asked for,
    /// clues off, no highlight, the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: ColorAlchemySpiresLitDrawing) -> [String] {
        var problems: [String] = []
        let label: String = shot(frame).label
        if let reason = drawing.sceneReason { problems.append("\(label): scene \(reason)") }
        if let reason = drawing.codeReason { problems.append("\(label): \(reason)") }
        if drawing.beat != frame.tick { problems.append("\(label): beat \(drawing.beat), not \(frame.tick)") }
        if drawing.look.tier != frame.tier { problems.append("\(label): look tier \(drawing.look.tier)") }
        if drawing.cluesOn { problems.append("\(label): the clues are on") }
        if drawing.highlighted != nil || drawing.highlightedKind != nil {
            problems.append("\(label): a part is highlighted")
        }
        if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
        return problems
    }

    /// The 11 game shader sources by pin name, with the issue of each that does not expand: the part vertex stage,
    /// the backdrop vertex stage, then the nine fragment programs in class order (`GoldenFrameSuite.shaderSources`,
    /// once per vertex stage).
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let noFragments: [(name: String, partClass: Int)] = []
        let parts: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: vertexPinName,
            vertex: { () throws -> String in
                try ColorAlchemySpiresShaders.expanded(ColorAlchemySpiresShaders.vertex,
                                                       named: ColorAlchemySpiresShaders.vertexName)
            },
            fragments: noFragments, expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        let backdrop: (sources: [(name: String, text: String)], issues: [String]) = GoldenFrameSuite.shaderSources(
            vertexName: backdropVertexPinName,
            vertex: { () throws -> String in
                try ColorAlchemySpiresShaders.expanded(ColorAlchemySpiresShaders.backdropVertex,
                                                       named: ColorAlchemySpiresShaders.backdropVertexName)
            },
            fragments: fragmentPrograms(),
            expand: { (program: Int) throws -> String in try Self.expandedFragment(program) })
        return (parts.sources + backdrop.sources, parts.issues + backdrop.issues)
    }

    // MARK: - T-R03G0509-017: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = SpireGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(wanted: GoldenFrameSuite.wanted(frames),
                                                             manifest: { Self.loadManifest() })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0509-017: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let frames: [GoldenFrame] = SpireGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> ColorAlchemySpiresLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: ColorAlchemySpiresLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: ColorAlchemySpiresLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: ColorAlchemySpiresLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: ColorAlchemySpiresLitDrawing, digest: String) -> String in
                "PROBE golden-frame \(frame.key) level=\(frame.level) tier=\(frame.tier) beat=\(drawing.beat) "
                    + "sha256=\(digest)"
            })
        for problem in result.problems {
            Issue.record(Comment(rawValue: problem))
        }
        let fixture: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.goldenManifestName)
        let issues: [String] = try GoldenManifest.checkOrWrite(digests: result.digests,
                                                               frames: GoldenFrameSuite.keyTiers(frames),
                                                               pins: pinned, fixture: fixture, writing: writing)
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0509-017: the 11 shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.pinnedShaderDigests.count, "\(sources.count) shader sources")
        #expect(ColorAlchemySpiresShaders.programOrder.count == Self.fragmentCount,
                "every program class has a pinned fragment")
        for source in sources {
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
        }
        // The pinned texts are the ones the drawing compiles.
        var byName: [String: String] = [:]
        for source in sources { byName[source.name] = source.text }
        for program in 0..<Self.fragmentCount {
            let compiled: LitProgramSource = ColorAlchemySpiresShaders.programSource(classIndex: program)
            let name: String = Self.fragmentPinName(program)
            #expect(byName[name] == compiled.fragment, "shader \(name): not the fragment the drawing compiles")
            let vertexPin: String = program == ColorAlchemySpiresShaders.backdropProgram
                ? Self.backdropVertexPinName : Self.vertexPinName
            let vertexText: String? = byName[vertexPin]
            let expandedCompiled: String? = try? ColorAlchemySpiresShaders.expanded(compiled.vertex,
                                                                                    named: compiled.vertexName)
            #expect(vertexText == expandedCompiled, "shader \(vertexPin): not the vertex stage of class \(program)")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pinnedShaderDigests) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0509-017: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = SpireGolden.frames
        let committed: [String: String] = GoldenFrameSuite.committedPins(bundle: Bundle.module)
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed,
                                                                   wanted: GoldenFrameSuite.wanted(frames))
        let beam: String = try Self.expandedFragment(Self.editedProgram)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: GoldenFrameSuite.keyTiers(frames), pins: pins,
            extraKey: GoldenFrameSet.key(level: Self.extraLevel, tier: 0), heroKey: GoldenFrameSet.heroKey,
            shader: (name: Self.fragmentPinName(Self.editedProgram), text: beam),
            shaderPins: Self.pinnedShaderDigests, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
