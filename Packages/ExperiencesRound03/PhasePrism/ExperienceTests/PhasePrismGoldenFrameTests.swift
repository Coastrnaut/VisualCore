// PhasePrismGoldenFrameTests — feature R03-G08-09 T-R03G0809-020 (agent D) (US2; FR-R03G0809-004 … 006;
// SC-R03G0809-003; research D2, D11 (lift Q2); data-model.md "Golden frames", "Golden manifest", "Shader source
// pins"; contracts/regression.md). The picture of Phase Prism does not drift (iOS simulator only). The scaffolding is
// the shared `GoldenFrameSuite` (key tiers, wanted keys, the committed pins, the Q2 shader source list of several
// vertex stages and the program list) of VisualCoreTestSupport; the bodies are the shared
// `GoldenManifest.namingProblems`, `checkOrWrite`, `alterationPins`, `alterationProblems` and `ShaderSourcePins.check`
// around `GoldenFrameRender.run` (VisualCoreRendering); nothing of an earlier game's wrappers is copied:
//   - goldenManifestNamesEveryFrame: `Fixtures/golden-frames.json` (`Bundle.module`, schema 1, `frames` {key: hex})
//     holds exactly the 21 keys of `PrismGolden.frames`; a missing, extra or malformed entry fails by its key.
//   - goldenFramesMatchTheirPins: each frame of `PrismGolden.frames` is drawn by `PhasePrismLitDrawing` alone (without
//     the glow pass of its effect scene) at its level's stored target setting (`entry.target`) and palette, beat 0
//     (`frame.tick`, `setBeat`), clues off (`setClues(false)`), no highlight, no celebration call (the drawing's
//     default factor 1), its tier's look (`PrismLookTable.standard`, whose quality tier the drawing compiles at) and
//     the R03-G08-05 framing (`camera` nil: `PhasePrismSceneCompiler.camera`), built by
//     `PhasePrismLitStillTests.drawing`, off screen at 256 × 256 through `GoldenFrameRender.run`. The drawing's
//     `codeReason` and `sceneReason` are nil. The SHA-256 of the RGBA bytes equals the manifest's pin (a failure names
//     key and tier: `hero tier 0`). One host for all 21 frames; every replaced drawing and the last one hold 0
//     `gpuParts` and the host leaks no GPU object. With `VC_WRITE_GOLDENS=1` the manifest is written to the source
//     fixture next to this file and the test fails on purpose ("regenerated; commit and rerun"); only when
//     `VC_WRITE_STILLS` names a folder is golden-<key>.png written there.
//   - shaderSourcesMatchTheirPins: the SHA-256 of the 20 expanded game shader sources (data-model.md): the part
//     vertex stage (`vertex`), the backdrop vertex stage (`backdrop-vertex`) and the eighteen fragment programs by
//     their file names (`PhasePrismShaders.fragmentName(program:)` for program classes 0 … 17: 0 frame, 1 cages,
//     2 chambers, 3 sources, 4 rings, 5 lights, 6 backdrop, 7 … 10 the highlight variants, 11 … 17 the clue
//     variants), listed by one call of the Q2 `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` over
//     `GoldenFrameSuite.programs(count:name:)`, each exactly the text the drawing compiles
//     (`programSource(classIndex:)`), the shared `vc/…` includes resolved, equals its pin; a pin "RECORD" prints
//     `PROBE shader-digest <name> <sha256>` and records an issue (fail-closed), so the lead fills it in from the
//     iOS 27.2 run (T-R03G0809-022).
//   - goldenAlterationsAreNamed: on in-memory copies a missing, extra and malformed entry, an altered hero digest
//     (`hero tier 0:`) and an edited rings fragment (`shader phase-prism-rings.frag:`, counterexample 1) each give
//     exactly the named failure. Before the manifest is generated the pins are well-formed stand-ins; while the
//     shader pins are "RECORD" the pinned-table part is skipped with a PROBE line and an in-memory pin proves it.
// No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import PhasePrismExperience
@testable import PhasePrismScene

@Suite(.serialized) @MainActor struct PhasePrismGoldenFrameTests {
    /// The number of golden frames: five levels at four tiers, then the hero.
    static let frameCount: Int = 21
    /// The number of fragment programs pinned: the eighteen program classes 0 … 17.
    static let fragmentCount: Int = 18
    /// The pin name of the expanded part vertex stage.
    static let vertexPinName: String = "vertex"
    /// The pin name of the expanded backdrop vertex stage.
    static let backdropVertexPinName: String = "backdrop-vertex"
    /// The program class of the edited source of the alteration test (counterexample 1: the rings program).
    static let editedProgram: Int = PhasePrismShaders.ringsProgram
    /// The pin name of the edited source of the alteration test.
    static let editedPinName: String = "phase-prism-rings.frag"
    /// The task that records the shader pins and the manifest on the iOS 27.2 run.
    static let recordTask: String = "T-R03G0809-022"
    /// The level id of the extra key of the alteration test (not in the golden set).
    static let extraLevel: String = "pp-099"
    /// The pinned SHA-256 of each expanded game shader source (UTF-8 bytes, includes resolved), recorded by the
    /// iOS 27.2 run of T-R03G0809-022 from its `PROBE shader-digest` lines (a "RECORD" pin prints the value).
    static let pins: [String: String] = [
        "vertex": "df297721dc0f58821408f3a4d1bcb5a3614847f6f2b6428097ec6e33a6fe31a7",
        "backdrop-vertex": "34780b5451d9d51290de2176f21ddfb043909915697b1f978d723afab4dd8800",
        "phase-prism-frame.frag": "7b52e49f8ad5cc266b7422d073fea27462e1ac6708ba15c62411960d041efa82",
        "phase-prism-cages.frag": "4a180b2a2b82779757baa0ded1cd13000573eb09c913fb8bf126ce787495af71",
        "phase-prism-chambers.frag": "a1939be735b51d91101bfaf5df04ecb7f8238f81a5cf0ab406ac1f29c7e1bbd3",
        "phase-prism-sources.frag": "d0c95d8f50fecc4acec7f8c076682864d39b2b2708c8dcccae1ad3cbdd91836f",
        "phase-prism-rings.frag": "4b3f9ea0eea95ecbef9c1b2a844f448968fc1ace221325b18f8eb98556ed853d",
        "phase-prism-lights.frag": "384a7a69fddf53160eee21be677ba9a6d06b3e3ea95c32fdc454ecdd0aa74e8c",
        "phase-prism-backdrop.frag": "672a568da4cbaf13e88de06e23b12f3bcd6c5adee6033cb3b4922f924875f83f",
        "phase-prism-cages-highlight.frag": "c56e5db2c494fee61860af8910274a7004aafda337756943d80750c1ae1c9b28",
        "phase-prism-chambers-highlight.frag": "6f864ad1995d21ae101ce74809edf3c8012fc8fc745cd1b063a21d31d98c371d",
        "phase-prism-sources-highlight.frag": "425be0928e18e5539fef9af5710027a38ad0dd0f4f9e715d7fc040db229649b2",
        "phase-prism-rings-highlight.frag": "f7e8e115362889460a49f80c2d82eb900e0be89d1ff59adc98e5817380b2f283",
        "phase-prism-cages-clue.frag": "b0097f362cc8110c7fe21786cca453246feba3d74745a80dafe996e14479fa5a",
        "phase-prism-sources-clue.frag": "05ad037744eddee2b0d518126b730456bc0f2612561e60e2238332231697b708",
        "phase-prism-rings-clue.frag": "07dedc691d5645855a2bfa47b9f801225a217c56ccaad51993c2efc37ebd9cd9",
        "phase-prism-lights-clue.frag": "4efa2dfae39f56e2c9b5cbc613ffbdfb0607423be235dc1b620f759fdf3d3ade",
        "phase-prism-cages-clue-highlight.frag": "463e0fe536aabe6dc1e28db3a095d7a4edf37710c2ce7a5c4784710ba809c840",
        "phase-prism-sources-clue-highlight.frag": "f98e92b9b9416def0fbf7ffb3b56fdb2ad0cb50a8682c93859471db7057f3c00",
        "phase-prism-rings-clue-highlight.frag": "19dd0ba3e67758299402e9e05aa4c914ad3087146071e7f9662b858acd5fcb9e",
    ]

    // MARK: - Helpers

    /// The pin name of fragment program class `program`: its file name, `fragmentName(program:)`.
    static func fragmentPinName(_ program: Int) -> String {
        PhasePrismShaders.fragmentName(program: program)
    }

    /// The expanded fragment of program class `program`, as the drawing's program table expands it: the backdrop
    /// fragment for class 6, else `fragment(program:)`, each under its `fragmentName(program:)`.
    /// - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedFragment(_ program: Int) throws -> String {
        if program == PhasePrismShaders.backdropProgram {
            return try PhasePrismShaders.expanded(PhasePrismShaders.backdropFragment,
                                                  named: PhasePrismShaders.backdropFragmentName)
        }
        return try PhasePrismShaders.expanded(PhasePrismShaders.fragment(program: program),
                                              named: PhasePrismShaders.fragmentName(program: program))
    }

    /// The expanded part vertex stage. - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedVertex() throws -> String {
        try PhasePrismShaders.expanded(PhasePrismShaders.vertex, named: PhasePrismShaders.vertexName)
    }

    /// The expanded backdrop vertex stage. - Throws: `ShaderSourceError` when an include is unknown.
    static func expandedBackdropVertex() throws -> String {
        try PhasePrismShaders.expanded(PhasePrismShaders.backdropVertex, named: PhasePrismShaders.backdropVertexName)
    }

    /// The render identity of `frame` for `GoldenFrameRender`.
    static func shot(_ frame: GoldenFrame) -> GoldenFrameShot {
        GoldenFrameShot(key: frame.key, tier: frame.tier, size: frame.size)
    }

    /// The lit drawing of `frame` without glow: its level at the stored target setting and its palette, its tier's
    /// look (the drawing compiles the snapshot at the look's quality tier), the beat `frame.tick` (0), clues off, no
    /// highlight, no celebration call and the framing camera (nil), built by `PhasePrismLitStillTests.drawing`.
    static func drawing(_ frame: GoldenFrame, curriculum: PrismCurriculum) throws -> PhasePrismLitDrawing {
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(frame.level, in: curriculum)
        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry, setting: entry.target,
                                                                                tier: frame.tier)
        drawing.setBeat(frame.tick)
        drawing.setClues(false)
        return drawing
    }

    /// The drawing's own checks of one frame: no refused scene, every part coded, the beat and tier asked for, clues
    /// off, no highlight, the default celebration factor, the framing camera.
    static func drawingProblems(_ frame: GoldenFrame, _ drawing: PhasePrismLitDrawing) -> [String] {
        var problems: [String] = []
        let label: String = shot(frame).label
        if let reason = drawing.sceneReason { problems.append("\(label): scene \(reason)") }
        if let reason = drawing.codeReason { problems.append("\(label): \(reason)") }
        if drawing.beat != frame.tick { problems.append("\(label): beat \(drawing.beat), not \(frame.tick)") }
        if drawing.look.tier != frame.tier { problems.append("\(label): look tier \(drawing.look.tier)") }
        if drawing.cluesOn { problems.append("\(label): the clues are on") }
        if drawing.highlighted != nil { problems.append("\(label): a part is highlighted") }
        if drawing.celebrationFactor != 1 {
            problems.append("\(label): celebration factor \(drawing.celebrationFactor), not 1")
        }
        if drawing.camera != nil { problems.append("\(label): a camera overrides the framing") }
        return problems
    }

    /// The 20 game shader sources by pin name, with the issue of each that does not expand: the part vertex stage,
    /// the backdrop vertex stage, then the eighteen fragment programs in class order (one call of the Q2
    /// `GoldenFrameSuite.shaderSources(vertices:fragments:expand:)` over `GoldenFrameSuite.programs(count:name:)`).
    static func shaderSources() -> (sources: [(name: String, text: String)], issues: [String]) {
        let vertices: [(name: String, text: () throws -> String)] = [
            (name: vertexPinName, text: { () throws -> String in try Self.expandedVertex() }),
            (name: backdropVertexPinName, text: { () throws -> String in try Self.expandedBackdropVertex() }),
        ]
        let fragments: [(name: String, partClass: Int)] = GoldenFrameSuite.programs(
            count: fragmentCount, name: { (program: Int) -> String in Self.fragmentPinName(program) })
        return GoldenFrameSuite.shaderSources(vertices: vertices, fragments: fragments,
                                              expand: { (program: Int) throws -> String in
                                                  try Self.expandedFragment(program)
                                              })
    }

    // MARK: - T-R03G0809-020: the manifest

    @Test func goldenManifestNamesEveryFrame() {
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let issues: [String] = GoldenManifest.namingProblems(
            wanted: GoldenFrameSuite.wanted(frames),
            manifest: { () -> Result<[String: Any], GoldenManifestError> in
                RegressionFixtures.manifest(bundle: Bundle.module, name: RegressionFixtures.goldenManifestName,
                                            folder: RegressionFixtures.fixturesFolder)
            })
        for issue in issues {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0809-020: the 21 frames

    @Test func goldenFramesMatchTheirPins() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let frames: [GoldenFrame] = PrismGolden.frames
        #expect(frames.count == Self.frameCount, "the golden set has \(frames.count) frames, not \(Self.frameCount)")
        let writing: Bool = RegressionFixtures.writingGoldens
        let loaded: (pins: [String: String]?, issue: String?) = GoldenFrameSuite.pinsOrIssue(bundle: Bundle.module,
                                                                                            writing: writing)
        if let issue = loaded.issue { Issue.record(Comment(rawValue: issue)) }
        guard let pinned = loaded.pins else { return }

        let result: GoldenFrameRenderResult = try GoldenFrameRender.run(
            frames: frames, shot: { (frame: GoldenFrame) -> GoldenFrameShot in Self.shot(frame) },
            stills: RegressionFixtures.stillsFolder,
            scene: { (frame: GoldenFrame) throws -> PhasePrismLitDrawing? in
                try Self.drawing(frame, curriculum: curriculum)
            },
            gpuParts: { (drawing: PhasePrismLitDrawing) -> Int in drawing.gpuParts },
            fallbackReason: { (drawing: PhasePrismLitDrawing) -> String? in drawing.fallbackReason },
            checks: { (frame: GoldenFrame, drawing: PhasePrismLitDrawing) -> [String] in
                Self.drawingProblems(frame, drawing)
            },
            probe: { (frame: GoldenFrame, drawing: PhasePrismLitDrawing, digest: String) -> String in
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

    // MARK: - T-R03G0809-020: the 20 shader sources

    @Test func shaderSourcesMatchTheirPins() {
        let listed: (sources: [(name: String, text: String)], issues: [String]) = Self.shaderSources()
        for issue in listed.issues {
            Issue.record(Comment(rawValue: issue))
        }
        let sources: [(name: String, text: String)] = listed.sources
        #expect(sources.count == Self.pins.count, "\(sources.count) shader sources")
        #expect(PhasePrismShaders.programOrder.count == Self.fragmentCount,
                "every program class has a pinned fragment")
        var names: Set<String> = []
        for source in sources {
            names.insert(source.name)
            #expect(!source.text.contains("#include"), "shader \(source.name): an include is left unresolved")
            #expect(Self.pins[source.name] != nil, "shader \(source.name): no pin entry")
        }
        #expect(names.count == sources.count, "the shader pin names are not unique")
        // The pinned texts are the ones the drawing compiles.
        var byName: [String: String] = [:]
        for source in sources { byName[source.name] = source.text }
        for program in 0..<Self.fragmentCount {
            let compiled: LitProgramSource = PhasePrismShaders.programSource(classIndex: program)
            let name: String = Self.fragmentPinName(program)
            #expect(byName[name] == compiled.fragment, "shader \(name): not the fragment the drawing compiles")
            let vertexPin: String = program == PhasePrismShaders.backdropProgram
                ? Self.backdropVertexPinName : Self.vertexPinName
            let vertexText: String? = byName[vertexPin]
            let expandedCompiled: String? = try? PhasePrismShaders.expanded(compiled.vertex,
                                                                            named: compiled.vertexName)
            #expect(vertexText == expandedCompiled, "shader \(vertexPin): not the vertex stage of class \(program)")
        }
        for issue in ShaderSourcePins.check(sources, pins: Self.pins) {
            Issue.record(Comment(rawValue: issue))
        }
    }

    // MARK: - T-R03G0809-020: the manifest, frame and shader alteration kinds (counterexample 1)

    @Test func goldenAlterationsAreNamed() throws {
        let frames: [GoldenFrame] = PrismGolden.frames
        let editedName: String = Self.fragmentPinName(Self.editedProgram)
        #expect(editedName == Self.editedPinName, "the rings program is named \(editedName)")
        #expect(Self.pins[editedName] != nil, "shader \(editedName): no pin entry")
        let committed: [String: String] = GoldenFrameSuite.committedPins(bundle: Bundle.module)
        let pins: [String: String] = GoldenManifest.alterationPins(committed: committed,
                                                                   wanted: GoldenFrameSuite.wanted(frames))
        let edited: String = try Self.expandedFragment(Self.editedProgram)
        let failures: [String] = GoldenManifest.alterationProblems(
            frames: GoldenFrameSuite.keyTiers(frames), pins: pins,
            extraKey: GoldenFrameSet.key(level: Self.extraLevel, tier: 0), heroKey: PrismGolden.heroKey,
            shader: (name: editedName, text: edited),
            shaderPins: Self.pins, recordTask: Self.recordTask)
        for failure in failures {
            Issue.record(Comment(rawValue: failure))
        }
    }
}
#endif
